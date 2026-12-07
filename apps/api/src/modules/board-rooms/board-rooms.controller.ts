/**
 * Board Rooms (tested in test/board-rooms.e2e.ts).
 *
 *  - Anyone with a business account creates a room: for a business deal (only the deal's own business may link it), a
 *    project, an investor–startup discussion, or general business.
 *  - Access: open (listed; anyone may ask to join; the owner approves), invite only (hidden; the owner invites by
 *    e-mail), or one-on-one (private; two people at most).
 *  - Confidential rooms: each joiner agrees to keep the discussion confidential; the time is recorded.
 *  - Inside: members, messages (encrypted at rest) and proposals the other side accepts or declines; "Go live" opens a
 *    U meet video meeting for every member.
 *  - After an agreement is signed, either party opens a private room for both businesses from the agreement.
 */
import { BadRequestException, Body, ConflictException, Controller, Delete, ForbiddenException, Get, HttpCode, Module, NotFoundException, Param, ParseUUIDPipe, Post, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { and, asc, desc, eq, gt, inArray, ne, sql } from 'drizzle-orm';
import { z } from 'zod';
import {
  BOARD_ROOM_ACCESS_SHORT, BOARD_ROOM_CONFIDENTIALITY, BOARD_ROOM_INVESTOR_NOTICE, BOARD_ROOM_KINDS, BoardRoomAcceptSchema, BoardRoomInviteSchema, BoardRoomJoinSchema, BoardRoomMessageSchema, BoardRoomSchema,
  type BoardRoomAccess, type BoardRoomKind,
} from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import { boardRoomMembers, boardRoomMessages, boardRooms, contracts, meetingAttendees, meetings, memberships, notifications, opportunities, organizations, users } from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, OptionalCtx, Public, RequireOrg, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';
import { Idempotent } from '../../common/idempotency';
import { decryptField, encryptField, randomDigits, randomToken } from '../../common/crypto';

type Room = typeof boardRooms.$inferSelect;
type Member = typeof boardRoomMembers.$inferSelect;
const LIVE_MINUTES = 60;
const OPEN_SEATS = ['active', 'invited'];

@ApiTags('board-rooms')
@Controller()
export class BoardRoomsController {
  constructor(@InjectDb() private db: Db, private audit: AuditService) {}

  // ------------------------------------------------------------------ helpers
  private async room(id: string) {
    const [r] = await this.db.select().from(boardRooms).where(eq(boardRooms.id, id)).limit(1);
    if (!r) throw new NotFoundException('Board room not found');
    return r;
  }
  private async me(roomId: string, userId: string | undefined) {
    if (!userId) return null;
    const [m] = await this.db.select().from(boardRoomMembers).where(and(eq(boardRoomMembers.roomId, roomId), eq(boardRoomMembers.userId, userId))).limit(1);
    return m ?? null;
  }
  private async active(ctx: RequestContext, id: string) {
    const r = await this.room(id);
    const m = await this.me(id, ctx.userId);
    if (!m || m.status !== 'active') throw new ForbiddenException('Only members of this board room can do that');
    return { r, m };
  }
  private async ownerOf(ctx: RequestContext, id: string) {
    const x = await this.active(ctx, id);
    if (x.m.role !== 'owner') throw new ForbiddenException('Only the room’s owner can do that');
    return x;
  }
  private async notify(userIds: string[], title: string, text: string, link: string) {
    const ids = [...new Set(userIds)];
    if (ids.length) await this.db.insert(notifications).values(ids.map((u) => ({ userId: u, kind: 'announcement', title, body: text, link })));
  }
  private async activeUserIds(roomId: string, except?: string) {
    const rows = await this.db.select({ u: boardRoomMembers.userId }).from(boardRoomMembers).where(and(eq(boardRoomMembers.roomId, roomId), eq(boardRoomMembers.status, 'active')));
    return rows.map((x) => x.u).filter((u) => u !== except);
  }
  private async seatsTaken(roomId: string) {
    const [x] = await this.db.select({ n: sql<number>`count(*)::int` }).from(boardRoomMembers).where(and(eq(boardRoomMembers.roomId, roomId), inArray(boardRoomMembers.status, OPEN_SEATS)));
    return Number(x?.n ?? 0);
  }
  private async system(roomId: string, text: string) {
    await this.db.insert(boardRoomMessages).values({ roomId, kind: 'system', body: encryptField(text) });
  }
  private async liveOf(r: Room) {
    if (!r.liveMeetingId) return null;
    const [m] = await this.db.select().from(meetings).where(eq(meetings.id, r.liveMeetingId)).limit(1);
    return m && m.status === 'scheduled' && m.endsAt.getTime() > Date.now() ? m : null;
  }
  private summary(r: Room, extra: { owner: string; members: number; deal: { id: string; title: string } | null; live: boolean; myStatus?: string | null }) {
    return {
      id: r.id, code: r.code, title: r.title, purpose: r.purpose.length > 240 ? `${r.purpose.slice(0, 237)}…` : r.purpose, kind: r.kind, kindLabel: BOARD_ROOM_KINDS[r.kind as BoardRoomKind],
      access: r.access, accessLabel: BOARD_ROOM_ACCESS_SHORT[r.access as BoardRoomAccess], confidential: r.confidential, status: r.status, createdAt: r.createdAt, ...extra,
    };
  }
  private async createRoom(ctx: RequestContext, v: { title: string; purpose: string; kind: string; access: string; confidential: boolean; opportunityId?: string | null; contractId?: string | null }, others: { userId: string; orgId: string }[] = []) {
    const code = `BR-${new Date().getFullYear()}-${randomDigits(6)}`;
    const r = await this.db.transaction(async (tx) => {
      const [r] = await tx.insert(boardRooms).values({ code, title: v.title, purpose: v.purpose, kind: v.kind, access: v.access, confidential: v.confidential, ownerUserId: ctx.userId, ownerOrgId: ctx.orgId!, opportunityId: v.opportunityId ?? null, contractId: v.contractId ?? null }).returning();
      const now = new Date();
      await tx.insert(boardRoomMembers).values([{ roomId: r.id, userId: ctx.userId, orgId: ctx.orgId!, role: 'owner', status: 'active', confidentialityAcceptedAt: v.confidential ? now : null, decidedAt: now },
        ...others.filter((o) => o.userId !== ctx.userId).map((o) => ({ roomId: r.id, userId: o.userId, orgId: o.orgId, status: 'active', invitedBy: ctx.userId, decidedAt: now }))]);
      return r;
    });
    await this.audit.record(ctx, { action: 'board_room.created', objectType: 'board_room', objectId: r.id, after: { code, kind: v.kind, access: v.access, confidential: v.confidential } });
    await this.system(r.id, 'Board room opened.');
    return r;
  }

  // ------------------------------------------------------------------ listing
  /** Open rooms anyone can ask to join (optionally for one deal). Signed-in viewers also see their own status. */
  @Public()
  @Get('public/board-rooms')
  async list(@OptionalCtx() ctx: RequestContext | null, @Query('deal') deal?: string, @Query('kind') kind?: string) {
    const rows = await this.db.select({ r: boardRooms, owner: organizations.displayName, deal: opportunities.title }).from(boardRooms)
      .innerJoin(organizations, eq(organizations.id, boardRooms.ownerOrgId)).leftJoin(opportunities, eq(opportunities.id, boardRooms.opportunityId))
      .where(and(eq(boardRooms.status, 'active'), eq(boardRooms.access, 'open'), deal && /^[0-9a-f-]{36}$/i.test(deal) ? eq(boardRooms.opportunityId, deal) : undefined, kind && kind in BOARD_ROOM_KINDS ? eq(boardRooms.kind, kind) : undefined))
      .orderBy(desc(boardRooms.updatedAt)).limit(200);
    const ids = rows.map((x) => x.r.id);
    const counts = ids.length ? await this.db.select({ id: boardRoomMembers.roomId, n: sql<number>`count(*)::int` }).from(boardRoomMembers).where(and(inArray(boardRoomMembers.roomId, ids), eq(boardRoomMembers.status, 'active'))).groupBy(boardRoomMembers.roomId) : [];
    const mine = ctx && ids.length ? await this.db.select({ id: boardRoomMembers.roomId, s: boardRoomMembers.status }).from(boardRoomMembers).where(and(inArray(boardRoomMembers.roomId, ids), eq(boardRoomMembers.userId, ctx.userId))) : [];
    const live = new Set((ids.length ? await this.db.select({ id: boardRooms.id }).from(boardRooms).innerJoin(meetings, eq(meetings.id, boardRooms.liveMeetingId)).where(and(inArray(boardRooms.id, ids), eq(meetings.status, 'scheduled'), gt(meetings.endsAt, new Date()))) : []).map((x) => x.id));
    return rows.map((x) => this.summary(x.r, { owner: x.owner, members: Number(counts.find((c) => c.id === x.r.id)?.n ?? 0), deal: x.r.opportunityId ? { id: x.r.opportunityId, title: x.deal ?? '' } : null, live: live.has(x.r.id), myStatus: mine.find((m) => m.id === x.r.id)?.s ?? null }));
  }

  /** Rooms I am in, asked to join, or am invited to. */
  @Get('board-rooms/mine')
  async mine(@Ctx() ctx: RequestContext) {
    const rows = await this.db.select({ r: boardRooms, m: boardRoomMembers, owner: organizations.displayName, deal: opportunities.title }).from(boardRoomMembers)
      .innerJoin(boardRooms, eq(boardRooms.id, boardRoomMembers.roomId)).innerJoin(organizations, eq(organizations.id, boardRooms.ownerOrgId)).leftJoin(opportunities, eq(opportunities.id, boardRooms.opportunityId))
      .where(and(eq(boardRoomMembers.userId, ctx.userId), inArray(boardRoomMembers.status, ['active', 'invited', 'requested']))).orderBy(desc(boardRooms.updatedAt)).limit(200);
    const ids = rows.map((x) => x.r.id);
    const counts = ids.length ? await this.db.select({ id: boardRoomMembers.roomId, n: sql<number>`count(*)::int` }).from(boardRoomMembers).where(and(inArray(boardRoomMembers.roomId, ids), eq(boardRoomMembers.status, 'active'))).groupBy(boardRoomMembers.roomId) : [];
    const waiting = ids.length ? await this.db.select({ id: boardRoomMembers.roomId, n: sql<number>`count(*)::int` }).from(boardRoomMembers).where(and(inArray(boardRoomMembers.roomId, ids), eq(boardRoomMembers.status, 'requested'))).groupBy(boardRoomMembers.roomId) : [];
    const live = new Set((ids.length ? await this.db.select({ id: boardRooms.id }).from(boardRooms).innerJoin(meetings, eq(meetings.id, boardRooms.liveMeetingId)).where(and(inArray(boardRooms.id, ids), eq(meetings.status, 'scheduled'), gt(meetings.endsAt, new Date()))) : []).map((x) => x.id));
    return rows.map((x) => ({ ...this.summary(x.r, { owner: x.owner, members: Number(counts.find((c) => c.id === x.r.id)?.n ?? 0), deal: x.r.opportunityId ? { id: x.r.opportunityId, title: x.deal ?? '' } : null, live: live.has(x.r.id), myStatus: x.m.status }),
      role: x.m.role, requests: x.m.role === 'owner' ? Number(waiting.find((c) => c.id === x.r.id)?.n ?? 0) : 0 }));
  }

  // ------------------------------------------------------------------ create
  @Post('board-rooms')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async create(@Ctx() ctx: RequestContext, @Body(body(BoardRoomSchema)) b: z.infer<typeof BoardRoomSchema>) {
    if (b.dealId) {
      const [o] = await this.db.select({ owner: opportunities.ownerOrgId }).from(opportunities).where(eq(opportunities.id, b.dealId)).limit(1);
      if (!o) throw new BadRequestException('Deal not found');
      if (!ctx.memberships.some((m) => m.organizationId === o.owner)) throw new ForbiddenException('Only the business that posted a deal can open its board room. Ask to join the deal’s room instead.');
    }
    const r = await this.createRoom(ctx, { ...b, opportunityId: b.dealId ?? null });
    return this.detail(ctx, r.id);
  }

  /** After signing: a private room for both businesses of a signed agreement (one per agreement; opened by either side). */
  @Post('board-rooms/from-agreement/:contractId')
  @RequireOrg()
  @HttpCode(200)
  async fromAgreement(@Ctx() ctx: RequestContext, @Param('contractId', ParseUUIDPipe) contractId: string) {
    const [c] = await this.db.select().from(contracts).where(eq(contracts.id, contractId)).limit(1);
    if (!c) throw new NotFoundException('Agreement not found');
    const mine = [c.issuerOrgId, c.counterpartyOrgId].find((o) => ctx.memberships.some((m) => m.organizationId === o));
    if (!mine) throw new ForbiddenException('Only the two parties to this agreement can open its board room');
    if (c.status !== 'executed') throw new ConflictException('The board room opens once both sides have signed');
    const [had] = await this.db.select().from(boardRooms).where(and(eq(boardRooms.contractId, contractId), eq(boardRooms.status, 'active'))).limit(1);
    if (had) {
      // A signer of either party who is not in yet is let in.
      const m = await this.me(had.id, ctx.userId);
      if (!m) await this.db.insert(boardRoomMembers).values({ roomId: had.id, userId: ctx.userId, orgId: mine, status: 'active', decidedAt: new Date() });
      else if (m.status !== 'active') await this.db.update(boardRoomMembers).set({ status: 'active', decidedAt: new Date() }).where(eq(boardRoomMembers.id, m.id));
      return this.detail(ctx, had.id);
    }
    const other = mine === c.issuerOrgId ? c.counterpartyOrgId : c.issuerOrgId;
    const admins = await this.db.select({ userId: memberships.userId, orgId: memberships.organizationId }).from(memberships)
      .where(and(eq(memberships.organizationId, other), eq(memberships.status, 'active'), inArray(memberships.role, ['org_owner', 'org_admin'])));
    const [orgs] = [await this.db.select({ id: organizations.id, n: organizations.displayName }).from(organizations).where(inArray(organizations.id, [c.issuerOrgId, c.counterpartyOrgId]))];
    const names = orgs.map((o) => o.n).join(' and ');
    const r = await this.createRoom({ ...ctx, orgId: mine }, { title: `${c.code} · ${c.title}`.slice(0, 140), purpose: `Private room for ${names} to run the signed agreement ${c.code}: progress, questions and changes.`, kind: 'project', access: 'invite', confidential: true, contractId: c.id, opportunityId: c.opportunityId }, admins);
    await this.notify(admins.map((a) => a.userId), `Board room opened for ${c.code}`, `A private board room for your signed agreement “${c.title}”. Both businesses are in.`, `/board-rooms/${r.id}`);
    return this.detail(ctx, r.id);
  }

  // ------------------------------------------------------------------ one room
  @Public()
  @Get('board-rooms/:id')
  async detail(@OptionalCtx() ctx: RequestContext | null, @Param('id', ParseUUIDPipe) id: string) {
    const r = await this.room(id);
    const m = await this.me(id, ctx?.userId);
    const isMember = m?.status === 'active';
    if (!isMember && r.access !== 'open' && !(m && ['invited', 'requested'].includes(m.status))) throw new NotFoundException('Board room not found');
    const [owner] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, r.ownerOrgId));
    const [deal] = r.opportunityId ? await this.db.select({ id: opportunities.id, title: opportunities.title }).from(opportunities).where(eq(opportunities.id, r.opportunityId)) : [];
    const [contract] = r.contractId ? await this.db.select({ id: contracts.id, code: contracts.code }).from(contracts).where(eq(contracts.id, r.contractId)) : [];
    const people = await this.db.select({ m: boardRoomMembers, name: users.fullName, org: organizations.displayName }).from(boardRoomMembers).innerJoin(users, eq(users.id, boardRoomMembers.userId)).innerJoin(organizations, eq(organizations.id, boardRoomMembers.orgId))
      .where(and(eq(boardRoomMembers.roomId, id), inArray(boardRoomMembers.status, ['active', 'invited', 'requested']))).orderBy(asc(boardRoomMembers.createdAt));
    const live = await this.liveOf(r);
    const active = people.filter((p) => p.m.status === 'active');
    const base = {
      ...this.summary(r, { owner: owner?.n ?? '', members: active.length, deal: deal ?? null, live: !!live, myStatus: m?.status ?? null }), purpose: r.purpose,
      contract: contract ?? null, confidentiality: r.confidential ? BOARD_ROOM_CONFIDENTIALITY : null, notice: r.kind === 'investor' ? BOARD_ROOM_INVESTOR_NOTICE : null,
      me: { signedIn: !!ctx, hasOrg: !!ctx?.orgId, status: m?.status ?? null, role: m?.role ?? null, note: m && m.status !== 'active' ? m.note : null,
        canRequest: !!ctx?.orgId && r.status === 'active' && r.access === 'open' && (!m || ['declined', 'left'].includes(m.status)) },
    };
    if (!isMember) return { ...base, members: active.map((p) => ({ name: p.org, role: p.m.role })), messages: [], requests: [], invited: [], liveRoom: null };
    const msgs = await this.messages(ctx!, id);
    const owner_ = m!.role === 'owner';
    return {
      ...base,
      members: active.map((p) => ({ id: p.m.id, userId: p.m.userId, name: p.name, org: p.org, role: p.m.role, joinedAt: p.m.decidedAt, confidentialityAccepted: !!p.m.confidentialityAcceptedAt })),
      requests: owner_ ? people.filter((p) => p.m.status === 'requested').map((p) => ({ id: p.m.id, name: p.name, org: p.org, note: p.m.note, at: p.m.createdAt })) : [],
      invited: people.filter((p) => p.m.status === 'invited').map((p) => ({ id: p.m.id, name: p.name, org: p.org, at: p.m.createdAt })),
      messages: msgs, liveRoom: live ? { meetingId: live.id, room: `/meetings/${live.id}/room`, until: live.endsAt } : null,
      seatsLeft: r.access === 'one_on_one' ? Math.max(0, 2 - (await this.seatsTaken(id))) : null,
    };
  }

  @Get('board-rooms/:id/messages')
  async messages(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    await this.active(ctx, id);
    const rows = await this.db.select({ x: boardRoomMessages, name: users.fullName, org: organizations.displayName }).from(boardRoomMessages)
      .leftJoin(users, eq(users.id, boardRoomMessages.userId)).leftJoin(organizations, eq(organizations.id, boardRoomMessages.orgId))
      .where(eq(boardRoomMessages.roomId, id)).orderBy(desc(boardRoomMessages.createdAt)).limit(300);
    return rows.reverse().map(({ x, name, org }) => ({ id: x.id, kind: x.kind, body: decryptField(x.body), name, org, mine: x.userId === ctx.userId, at: x.createdAt,
      proposal: x.kind === 'proposal' ? { status: x.proposalStatus, answeredAt: x.answeredAt, canAnswer: x.proposalStatus === 'open' && x.userId !== ctx.userId, canWithdraw: x.proposalStatus === 'open' && x.userId === ctx.userId } : null }));
  }

  @Post('board-rooms/:id/messages')
  @HttpCode(201)
  async post(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(BoardRoomMessageSchema)) b: z.infer<typeof BoardRoomMessageSchema>) {
    const { r, m } = await this.active(ctx, id);
    if (r.status !== 'active') throw new ConflictException('This board room is closed');
    await this.db.insert(boardRoomMessages).values({ roomId: id, userId: ctx.userId, orgId: m.orgId, kind: b.kind, body: encryptField(b.body), proposalStatus: b.kind === 'proposal' ? 'open' : null });
    await this.db.update(boardRooms).set({ updatedAt: new Date() }).where(eq(boardRooms.id, id));
    if (b.kind === 'proposal') {
      await this.audit.record(ctx, { action: 'board_room.proposal_made', objectType: 'board_room', objectId: id });
      await this.notify(await this.activeUserIds(id, ctx.userId), `New proposal in ${r.title}`, 'Open the board room to accept or decline it.', `/board-rooms/${id}`);
    }
    return this.messages(ctx, id);
  }

  @Post('board-rooms/:id/proposals/:msgId/:decision')
  @HttpCode(200)
  async answer(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Param('msgId', ParseUUIDPipe) msgId: string, @Param('decision') decision: string) {
    if (!['accept', 'decline', 'withdraw'].includes(decision)) throw new BadRequestException('Accept, decline or withdraw');
    const { r } = await this.active(ctx, id);
    const [x] = await this.db.select().from(boardRoomMessages).where(and(eq(boardRoomMessages.id, msgId), eq(boardRoomMessages.roomId, id), eq(boardRoomMessages.kind, 'proposal'))).limit(1);
    if (!x) throw new NotFoundException('Proposal not found');
    if (x.proposalStatus !== 'open') throw new ConflictException('This proposal was already answered');
    if ((decision === 'withdraw') !== (x.userId === ctx.userId)) throw new ForbiddenException(decision === 'withdraw' ? 'Only its author can withdraw a proposal' : 'You cannot answer your own proposal');
    const status = decision === 'accept' ? 'accepted' : decision === 'decline' ? 'declined' : 'withdrawn';
    await this.db.update(boardRoomMessages).set({ proposalStatus: status, answeredBy: ctx.userId, answeredAt: new Date() }).where(eq(boardRoomMessages.id, msgId));
    const [u] = await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, ctx.userId));
    await this.system(id, `${u?.n ?? 'A member'} ${status} a proposal.`);
    await this.audit.record(ctx, { action: `board_room.proposal_${status}`, objectType: 'board_room', objectId: id, after: { message: msgId } });
    if (x.userId && x.userId !== ctx.userId) await this.notify([x.userId], `Your proposal was ${status}`, `In ${r.title}.`, `/board-rooms/${id}`);
    return this.messages(ctx, id);
  }

  // ------------------------------------------------------------------ joining
  @Post('board-rooms/:id/join')
  @RequireOrg()
  @HttpCode(200)
  async join(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(BoardRoomJoinSchema)) b: z.infer<typeof BoardRoomJoinSchema>) {
    const r = await this.room(id);
    if (r.access !== 'open') throw new NotFoundException('Board room not found');
    if (r.status !== 'active') throw new ConflictException('This board room is closed');
    if (r.confidential && !b.acceptConfidentiality) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { acceptConfidentiality: 'Agree to keep the discussion confidential to join this room' } });
    const m = await this.me(id, ctx.userId);
    if (m && ['active', 'requested', 'invited'].includes(m.status)) throw new ConflictException(m.status === 'active' ? 'You are already in this room' : m.status === 'invited' ? 'You are already invited: accept the invitation' : 'You already asked to join');
    if (m?.status === 'removed') throw new ForbiddenException('The owner removed you from this room');
    const values = { status: 'requested', orgId: ctx.orgId!, note: b.note, confidentialityAcceptedAt: r.confidential ? new Date() : null, decidedBy: null, decidedAt: null, createdAt: new Date() };
    if (m) await this.db.update(boardRoomMembers).set(values).where(eq(boardRoomMembers.id, m.id));
    else await this.db.insert(boardRoomMembers).values({ roomId: id, userId: ctx.userId, ...values });
    const [org] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, ctx.orgId!));
    await this.notify([r.ownerUserId], `${org?.n ?? 'A business'} asks to join ${r.title}`, b.note, `/board-rooms/${id}`);
    await this.audit.record(ctx, { action: 'board_room.join_requested', objectType: 'board_room', objectId: id });
    return this.detail(ctx, id);
  }

  @Post('board-rooms/:id/members/:memberId/:decision')
  @HttpCode(200)
  async decide(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Param('memberId', ParseUUIDPipe) memberId: string, @Param('decision') decision: string) {
    if (decision !== 'approve' && decision !== 'decline') throw new BadRequestException('Approve or decline');
    const { r } = await this.ownerOf(ctx, id);
    const [x] = await this.db.select().from(boardRoomMembers).where(and(eq(boardRoomMembers.id, memberId), eq(boardRoomMembers.roomId, id))).limit(1);
    if (!x || x.status !== 'requested') throw new ConflictException('This request was already answered');
    if (decision === 'approve' && r.access === 'one_on_one' && (await this.seatsTaken(id)) >= 2) throw new ConflictException('A one-on-one room holds two people');
    await this.db.update(boardRoomMembers).set({ status: decision === 'approve' ? 'active' : 'declined', decidedBy: ctx.userId, decidedAt: new Date() }).where(eq(boardRoomMembers.id, memberId));
    const [u] = await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, x.userId));
    if (decision === 'approve') await this.system(id, `${u?.n ?? 'A member'} joined.`);
    await this.notify([x.userId], decision === 'approve' ? `You are in: ${r.title}` : `Your request to join ${r.title} was declined`, decision === 'approve' ? 'Open the board room to join the discussion.' : 'The owner decided not to add you this time.', decision === 'approve' ? `/board-rooms/${id}` : '/board-rooms');
    await this.audit.record(ctx, { action: `board_room.join_${decision === 'approve' ? 'approved' : 'declined'}`, objectType: 'board_room', objectId: id, after: { member: x.userId } });
    return this.detail(ctx, id);
  }

  @Post('board-rooms/:id/invite')
  @HttpCode(200)
  async invite(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(BoardRoomInviteSchema)) b: z.infer<typeof BoardRoomInviteSchema>) {
    const { r } = await this.ownerOf(ctx, id);
    if (r.status !== 'active') throw new ConflictException('This board room is closed');
    const [u] = await this.db.select({ id: users.id, org: memberships.organizationId }).from(users).innerJoin(memberships, and(eq(memberships.userId, users.id), eq(memberships.status, 'active')))
      .innerJoin(organizations, eq(organizations.id, memberships.organizationId)).where(and(eq(users.email, b.email), ne(organizations.type, 'platform'))).limit(1);
    if (!u) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { email: 'No COLLABIZ business account uses this e-mail. Ask them to join first.' } });
    const m = await this.me(id, u.id);
    if (m && ['active', 'invited'].includes(m.status)) throw new ConflictException(m.status === 'active' ? 'They are already in this room' : 'They are already invited');
    if (r.access === 'one_on_one' && (await this.seatsTaken(id)) >= 2) throw new ConflictException('A one-on-one room holds two people');
    const values = { status: 'invited', orgId: u.org, note: b.note ?? null, invitedBy: ctx.userId, decidedBy: null, decidedAt: null, confidentialityAcceptedAt: null, createdAt: new Date() };
    if (m) await this.db.update(boardRoomMembers).set(values).where(eq(boardRoomMembers.id, m.id));
    else await this.db.insert(boardRoomMembers).values({ roomId: id, userId: u.id, ...values });
    await this.notify([u.id], `Invitation: ${r.title}`, b.note ?? 'You are invited to a board room. Open it to accept.', `/board-rooms/${id}`);
    await this.audit.record(ctx, { action: 'board_room.invited', objectType: 'board_room', objectId: id, after: { user: u.id } });
    return this.detail(ctx, id);
  }

  @Post('board-rooms/:id/accept')
  @HttpCode(200)
  async accept(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(BoardRoomAcceptSchema)) b: z.infer<typeof BoardRoomAcceptSchema>) {
    const r = await this.room(id);
    const m = await this.me(id, ctx.userId);
    if (!m || m.status !== 'invited') throw new NotFoundException('No invitation to this room');
    if (r.confidential && !b.acceptConfidentiality) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { acceptConfidentiality: 'Agree to keep the discussion confidential to join this room' } });
    await this.db.update(boardRoomMembers).set({ status: 'active', decidedAt: new Date(), confidentialityAcceptedAt: r.confidential ? new Date() : null }).where(eq(boardRoomMembers.id, m.id));
    const [u] = await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, ctx.userId));
    await this.system(id, `${u?.n ?? 'A member'} joined.`);
    await this.notify([r.ownerUserId], `${u?.n ?? 'Your invitee'} joined ${r.title}`, 'They accepted your invitation.', `/board-rooms/${id}`);
    return this.detail(ctx, id);
  }

  @Post('board-rooms/:id/leave')
  @HttpCode(200)
  async leave(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const m = await this.me(id, ctx.userId);
    if (!m || !['active', 'invited', 'requested'].includes(m.status)) throw new NotFoundException();
    if (m.role === 'owner') throw new BadRequestException('The owner closes the room instead of leaving it');
    await this.db.update(boardRoomMembers).set({ status: m.status === 'invited' ? 'declined' : 'left', decidedAt: new Date() }).where(eq(boardRoomMembers.id, m.id));
    if (m.status === 'active') { const [u] = await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, ctx.userId)); await this.system(id, `${u?.n ?? 'A member'} left.`); }
    return { ok: true };
  }

  @Delete('board-rooms/:id/members/:memberId')
  @HttpCode(200)
  async remove(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Param('memberId', ParseUUIDPipe) memberId: string) {
    await this.ownerOf(ctx, id);
    const [x] = await this.db.update(boardRoomMembers).set({ status: 'removed', decidedBy: ctx.userId, decidedAt: new Date() })
      .where(and(eq(boardRoomMembers.id, memberId), eq(boardRoomMembers.roomId, id), ne(boardRoomMembers.role, 'owner'), inArray(boardRoomMembers.status, ['active', 'invited']))).returning();
    if (!x) throw new NotFoundException('Member not found');
    await this.audit.record(ctx, { action: 'board_room.member_removed', objectType: 'board_room', objectId: id, after: { member: x.userId } });
    return this.detail(ctx, id);
  }

  @Post('board-rooms/:id/close')
  @HttpCode(200)
  async close(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const { r } = await this.ownerOf(ctx, id);
    await this.db.update(boardRooms).set({ status: 'closed', updatedAt: new Date() }).where(eq(boardRooms.id, id));
    const live = await this.liveOf(r);
    if (live) await this.db.update(meetings).set({ status: 'completed' }).where(eq(meetings.id, live.id));
    await this.system(id, 'Board room closed by the owner. The discussion stays readable for members.');
    await this.audit.record(ctx, { action: 'board_room.closed', objectType: 'board_room', objectId: id });
    return this.detail(ctx, id);
  }

  // ------------------------------------------------------------------ live discussion (U meet)
  /** Starts (or returns) the live video discussion: a U meet meeting with every member as an attendee. */
  @Post('board-rooms/:id/live')
  @HttpCode(200)
  async goLive(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const { r, m } = await this.active(ctx, id);
    if (r.status !== 'active') throw new ConflictException('This board room is closed');
    const now = new Date();
    let live = await this.liveOf(r);
    const members = await this.db.select({ userId: boardRoomMembers.userId, orgId: boardRoomMembers.orgId }).from(boardRoomMembers).where(and(eq(boardRoomMembers.roomId, id), eq(boardRoomMembers.status, 'active')));
    if (!live) {
      live = await this.db.transaction(async (tx) => {
        const [mt] = await tx.insert(meetings).values({ title: `Board room: ${r.title}`.slice(0, 200), agenda: r.purpose.slice(0, 1000), startsAt: now, endsAt: new Date(now.getTime() + LIVE_MINUTES * 60_000), organizerUserId: ctx.userId, organizerOrgId: m.orgId, roomKey: randomToken(12) }).returning();
        await tx.insert(meetingAttendees).values(members.map((x) => ({ meetingId: mt.id, userId: x.userId, organizationId: x.orgId, rsvp: x.userId === ctx.userId ? 'accepted' : 'pending' })));
        await tx.update(boardRooms).set({ liveMeetingId: mt.id, updatedAt: now }).where(eq(boardRooms.id, id));
        return mt;
      });
      const [u] = await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, ctx.userId));
      await this.system(id, `${u?.n ?? 'A member'} started a live discussion.`);
      await this.notify(members.map((x) => x.userId).filter((u) => u !== ctx.userId), `Live now: ${r.title}`, `${u?.n ?? 'A member'} started a live discussion in the board room.`, `/meetings/${live.id}/room`);
      await this.audit.record(ctx, { action: 'board_room.live_started', objectType: 'board_room', objectId: id, after: { meeting: live.id } });
    } else {
      // Members who joined the room after the call started are added to it.
      const [att] = await this.db.select({ id: meetingAttendees.id }).from(meetingAttendees).where(and(eq(meetingAttendees.meetingId, live.id), eq(meetingAttendees.userId, ctx.userId))).limit(1);
      if (!att) await this.db.insert(meetingAttendees).values({ meetingId: live.id, userId: ctx.userId, organizationId: m.orgId, rsvp: 'accepted' });
    }
    return { meetingId: live.id, room: `/meetings/${live.id}/room`, until: live.endsAt };
  }
}

@Module({ controllers: [BoardRoomsController] })
export class BoardRoomsModule {}
