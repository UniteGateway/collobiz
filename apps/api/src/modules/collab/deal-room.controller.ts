/**
 * Business deals pages and the deal dashboard (tested in test/deal-room.e2e.ts).
 *
 *  - GET public/deals: every live deal, grouped by type, for the "Business deals" page (no sign-in).
 *  - GET public/deals/:id: one deal's dashboard — the owner's return projection and chart points, a risk meter worked
 *    out from the facts on the page (each factor listed), protections offered, a market study with sources, the
 *    documents vault (titles for everyone; each file opens only for those its access allows), pictures, videos, expert
 *    advice and Connect. Signed-in viewers also get what applies to them (their interest, their expert session).
 *  - The deal owner's admins and the Unite team (moderators) fill the dashboard and the vault.
 *  - Expert advice: a business asks for an online session; the Unite team schedules it as a U meet meeting.
 */
import { BadRequestException, Body, ConflictException, Controller, Delete, ForbiddenException, Get, HttpCode, NotFoundException, Param, ParseUUIDPipe, Post, Put, Query, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiConsumes, ApiTags } from '@nestjs/swagger';
import { and, asc, desc, eq, inArray, ne, or, isNull, lt, sql } from 'drizzle-orm';
import { z } from 'zod';
import {
  DEAL_FILE_ACCESS, DEAL_FILE_CODES, DealDashboardSchema, EXPERT_STATUS_LABELS, ExpertRequestSchema, ExpertScheduleSchema, OFFER_OPEN, dealFileLabel, defaultFileAccess, inUniteWindow,
  isRegulatedCategory, offerCategoryLabel, riskMeter, roiProjection, sectorName, securityLabel, type DealFileAccess, type DealRoi, type OfferStatus, type RiskFacts,
} from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import {
  businessOffers, dealDashboards, dealExpertSessions, dealFiles, groupCompanies, meetingAttendees, meetings, memberships, notifications, offerInterests, opportunities, organizations, users,
} from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, OptionalCtx, Public, RequireOrg, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';
import { Idempotent } from '../../common/idempotency';
import { MAX_UPLOAD_BYTES, StorageService } from '../../common/adapters';
import { randomDigits, randomToken } from '../../common/crypto';
import { viewerOf } from '../../common/viewer';
import { SOURCE_LABELS } from './labels';

type Offer = typeof businessOffers.$inferSelect;
type Dash = typeof dealDashboards.$inferSelect;
type FileRow = typeof dealFiles.$inferSelect;
const FileMetaSchema = z.object({ kind: z.enum(DEAL_FILE_CODES), title: z.string().trim().min(2).max(120), access: z.enum(['public', 'members', 'after_connect']).optional() });
const ExpertCloseSchema = z.object({ status: z.enum(['done', 'cancelled']), note: z.string().trim().max(600).optional() });
const live = (b: Offer) => OFFER_OPEN.includes(b.status as OfferStatus) && !inUniteWindow(b);
const IMAGE = /^image\//;

@ApiTags('business-deals')
@Controller()
export class DealRoomController {
  constructor(@InjectDb() private db: Db, private audit: AuditService, private storage: StorageService) {}

  // ------------------------------------------------------------------ helpers
  private moderator(ctx: RequestContext | null) {
    return !!ctx && viewerOf(ctx).platform && (ctx.caps.has('opportunity.moderate') || ctx.platformRoles.includes('super_admin'));
  }
  private manager(ctx: RequestContext | null, orgId: string) {
    return !!ctx && ctx.memberships.some((m) => m.organizationId === orgId && (m.role === 'org_owner' || m.role === 'org_admin'));
  }
  private member(ctx: RequestContext | null, orgId: string) {
    return !!ctx && ctx.memberships.some((m) => m.organizationId === orgId);
  }
  private async load(id: string) {
    const [r] = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName, ownerCity: organizations.city, kyb: organizations.verificationStatus, unite: groupCompanies.organizationId })
      .from(businessOffers).innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .leftJoin(groupCompanies, eq(groupCompanies.organizationId, opportunities.ownerOrgId)).where(eq(businessOffers.opportunityId, id)).limit(1);
    if (!r) throw new NotFoundException('Deal not found');
    return r;
  }
  /** A deal anyone can see is live; its owner and the Unite team can also see it before and after. */
  private async visible(id: string, ctx: RequestContext | null) {
    const r = await this.load(id);
    if (!live(r.b) && !this.member(ctx, r.o.ownerOrgId) && !this.moderator(ctx)) throw new NotFoundException('Deal not found');
    return r;
  }
  private async editable(id: string, ctx: RequestContext) {
    const r = await this.load(id);
    if (!this.manager(ctx, r.o.ownerOrgId) && !this.moderator(ctx)) throw new ForbiddenException('Only an admin of the business that owns this deal, or the Unite team, can change its dashboard');
    return r;
  }
  private ownerKind(r: { b: Offer; kyb: string | null; unite: string | null }): RiskFacts['owner'] {
    return r.b.source === 'agent' ? 'public_page' : r.unite ? 'unite' : r.kyb === 'verified' ? 'verified' : 'unverified';
  }
  private facts(r: { b: Offer; kyb: string | null; unite: string | null }, d: Dash | undefined, files: FileRow[]): RiskFacts {
    const roi = d?.roi ? roiProjection(d.roi as DealRoi) : null;
    return {
      owner: this.ownerKind(r), upfrontRequired: r.b.upfrontRequired, securities: d?.securities.length ?? 0,
      roi: roi ? { paybackMonth: roi.paybackMonth, checked: !!d?.roiCheckedAt } : null, marketSources: d?.market?.sources?.length ?? 0,
      hasAgreement: files.some((f) => f.kind === 'agreement'), documents: files.filter((f) => f.kind !== 'image').length, regulated: isRegulatedCategory(r.b.category),
    };
  }
  private async acceptedInterest(id: string, orgId: string | null | undefined) {
    if (!orgId) return false;
    const [x] = await this.db.select({ id: offerInterests.id }).from(offerInterests).where(and(eq(offerInterests.opportunityId, id), eq(offerInterests.orgId, orgId), eq(offerInterests.status, 'accepted'))).limit(1);
    return !!x;
  }
  /** Whether this viewer may open a file, and if not, what they need to do. */
  private fileAccess(f: FileRow, v: { signedIn: boolean; hasOrg: boolean; insider: boolean; accepted: boolean }): { open: boolean; need: string | null } {
    if (v.insider || f.access === 'public') return { open: true, need: null };
    if (f.access === 'members') return v.hasOrg ? { open: true, need: null } : { open: false, need: v.signedIn ? 'Choose your business account to open' : 'Sign in to open' };
    return v.accepted ? { open: true, need: null } : { open: false, need: v.signedIn ? 'Opens after the owner accepts your interest' : 'Sign in and Connect; opens after your interest is accepted' };
  }
  private async notifyOrg(orgId: string, title: string, text: string, link: string) {
    const ms = await this.db.select({ u: memberships.userId }).from(memberships).where(and(eq(memberships.organizationId, orgId), eq(memberships.status, 'active')));
    if (ms.length) await this.db.insert(notifications).values(ms.map((m) => ({ userId: m.u, kind: 'announcement', title, body: text, link })));
  }
  private async notifyStaff(title: string, text: string, link: string) {
    const ms = await this.db.selectDistinct({ u: memberships.userId }).from(memberships).where(and(eq(memberships.status, 'active'), inArray(memberships.role, ['unite_admin', 'super_admin'])));
    if (ms.length) await this.db.insert(notifications).values(ms.map((m) => ({ userId: m.u, kind: 'announcement', title, body: text, link })));
  }

  // ------------------------------------------------------------------ the Business deals page
  /** Every live deal with what the list shows: type, place, investment (owner's figure), risk band and a cover picture. */
  @Public()
  @Get('public/deals')
  async list(@Query('category') category?: string, @Query('q') q?: string) {
    const open = and(inArray(businessOffers.status, OFFER_OPEN), or(isNull(businessOffers.uniteReviewUntil), sql`${businessOffers.uniteReleasedAt} is not null`, lt(businessOffers.uniteReviewUntil, new Date())));
    const counts = await this.db.select({ c: businessOffers.category, n: sql<number>`count(*)::int` }).from(businessOffers).where(open).groupBy(businessOffers.category);
    const term = q?.trim().slice(0, 80);
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName, kyb: organizations.verificationStatus, unite: groupCompanies.organizationId })
      .from(businessOffers).innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .leftJoin(groupCompanies, eq(groupCompanies.organizationId, opportunities.ownerOrgId))
      .where(and(open, category ? eq(businessOffers.category, category) : undefined,
        term ? sql`(${opportunities.title} ilike ${'%' + term + '%'} or ${opportunities.summary} ilike ${'%' + term + '%'} or ${opportunities.city} ilike ${'%' + term + '%'} or ${opportunities.region} ilike ${'%' + term + '%'})` : undefined))
      .orderBy(desc(opportunities.publishedAt)).limit(200);
    const ids = rows.map((r) => r.o.id);
    const dashes = ids.length ? await this.db.select().from(dealDashboards).where(inArray(dealDashboards.opportunityId, ids)) : [];
    const files = ids.length ? await this.db.select().from(dealFiles).where(inArray(dealFiles.opportunityId, ids)).orderBy(asc(dealFiles.createdAt)) : [];
    const byType = counts.map((c) => ({ category: c.c, label: offerCategoryLabel(c.c), count: Number(c.n) })).sort((a, b) => b.count - a.count);
    return {
      total: byType.reduce((t, c) => t + c.count, 0), byType,
      items: rows.map((r) => {
        const d = dashes.find((x) => x.opportunityId === r.o.id); const fs = files.filter((f) => f.opportunityId === r.o.id);
        const cover = fs.find((f) => f.kind === 'image' && f.access === 'public' && IMAGE.test(f.mime));
        const risk = riskMeter(this.facts(r, d, fs));
        const roi = d?.roi ? roiProjection(d.roi as DealRoi) : null;
        return {
          id: r.o.id, code: r.o.code, title: r.o.title, summary: r.o.summary.length > 200 ? `${r.o.summary.slice(0, 197)}…` : r.o.summary, category: r.b.category, categoryLabel: offerCategoryLabel(r.b.category),
          side: r.b.side, sectorName: sectorName(r.o.sector), city: r.o.city, region: r.o.region, source: r.b.source, sourceLabel: SOURCE_LABELS[r.b.source] ?? SOURCE_LABELS.member,
          publisher: r.b.source === 'agent' ? (r.b.sourceName ?? null) : r.o.buyerConfidential ? null : r.owner, verified: r.b.source !== 'agent' && (!!r.unite || r.kyb === 'verified'), unite: !!r.unite,
          investment: d?.roi?.investment ?? null, paybackMonth: roi?.paybackMonth ?? null, risk: { score: risk.score, band: risk.band, label: risk.bandLabel },
          documents: fs.filter((f) => f.kind !== 'image').length, cover: cover ? this.storage.signedUrl(cover.objectKey, 3600) : null, publishedAt: r.o.publishedAt, expiresOn: r.b.expiresOn,
        };
      }),
    };
  }

  // ------------------------------------------------------------------ one deal's dashboard
  @Public()
  @Get('public/deals/:id')
  async dashboard(@OptionalCtx() ctx: RequestContext | null, @Param('id', ParseUUIDPipe) id: string) {
    const r = await this.visible(id, ctx);
    const [d] = await this.db.select().from(dealDashboards).where(eq(dealDashboards.opportunityId, id)).limit(1);
    const files = await this.db.select().from(dealFiles).where(eq(dealFiles.opportunityId, id)).orderBy(asc(dealFiles.createdAt));
    const insider = this.member(ctx, r.o.ownerOrgId) || this.moderator(ctx);
    const canEdit = !!ctx && (this.manager(ctx, r.o.ownerOrgId) || this.moderator(ctx));
    const accepted = await this.acceptedInterest(id, ctx?.orgId);
    const v = { signedIn: !!ctx, hasOrg: !!ctx?.orgId, insider, accepted };
    const roi = d?.roi ? roiProjection(d.roi as DealRoi) : null;
    const [checker] = d?.roiCheckedBy ? await this.db.select({ n: users.fullName }).from(users).where(eq(users.id, d.roiCheckedBy)) : [];
    const myInterest = ctx?.orgId && !this.member(ctx, r.o.ownerOrgId)
      ? (await this.db.select({ reference: offerInterests.reference, status: offerInterests.status }).from(offerInterests).where(and(eq(offerInterests.opportunityId, id), eq(offerInterests.orgId, ctx.orgId), ne(offerInterests.status, 'withdrawn'))).limit(1))[0] ?? null : null;
    const mySession = ctx?.orgId
      ? (await this.db.select().from(dealExpertSessions).where(and(eq(dealExpertSessions.opportunityId, id), eq(dealExpertSessions.orgId, ctx.orgId))).orderBy(desc(dealExpertSessions.createdAt)).limit(1))[0] ?? null : null;
    const regulated = isRegulatedCategory(r.b.category);
    const showPublisher = r.b.source === 'agent' ? (r.b.sourceName ?? 'Public page') : r.o.buyerConfidential && !insider ? 'Confidential — revealed after the owner accepts your interest' : r.owner;
    return {
      id: r.o.id, code: r.o.code, title: r.o.title, summary: r.o.summary, category: r.b.category, categoryLabel: offerCategoryLabel(r.b.category), side: r.b.side, sector: r.o.sector, sectorName: sectorName(r.o.sector),
      city: r.o.city, region: r.o.region, eligibility: r.b.eligibility, territory: r.b.territory, upfrontRequired: r.b.upfrontRequired, upfrontAmount: r.b.upfrontAmount, expiresOn: r.b.expiresOn,
      publishedAt: r.o.publishedAt, status: r.b.status, live: live(r.b), regulated,
      owner: { name: showPublisher, city: r.b.source === 'agent' ? null : r.ownerCity, verified: r.b.source !== 'agent' && (!!r.unite || r.kyb === 'verified'), unite: !!r.unite },
      source: r.b.source, sourceLabel: SOURCE_LABELS[r.b.source] ?? SOURCE_LABELS.member, sourceUrl: r.b.source === 'agent' ? r.b.sourceUrl : null,
      roi: d?.roi && !regulated ? { ...(d.roi as DealRoi), ...roi!, checked: d.roiCheckedAt ? { by: checker?.n ?? 'Unite team', at: d.roiCheckedAt } : null } : null,
      risk: riskMeter(this.facts(r, d, files)),
      securities: (d?.securities ?? []).map((s) => ({ ...s, label: securityLabel(s.kind) })),
      market: d?.market ?? null,
      videos: d?.videos ?? [],
      media: files.filter((f) => f.kind === 'image' && IMAGE.test(f.mime) && this.fileAccess(f, v).open).map((f) => ({ id: f.id, title: f.title, url: this.storage.signedUrl(f.objectKey, 3600) })),
      documents: files.filter((f) => f.kind !== 'image').map((f) => {
        const a = this.fileAccess(f, v);
        return { id: f.id, kind: f.kind, kindLabel: dealFileLabel(f.kind), title: f.title, size: f.size, mime: f.mime, access: f.access, accessLabel: DEAL_FILE_ACCESS[f.access as DealFileAccess], canOpen: a.open, need: a.need, addedAt: f.createdAt };
      }),
      expert: { available: d?.expertAvailable ?? true, mine: mySession ? { reference: mySession.reference, status: mySession.status, statusLabel: EXPERT_STATUS_LABELS[mySession.status], startsAt: mySession.startsAt, room: mySession.meetingId ? `/meetings/${mySession.meetingId}/room` : null } : null },
      viewer: { signedIn: !!ctx, hasOrg: !!ctx?.orgId, isOwner: this.member(ctx, r.o.ownerOrgId), canEdit, canConnect: !!ctx?.orgId && !this.member(ctx, r.o.ownerOrgId) && live(r.b) && !regulated, myInterest },
      notice: regulated ? 'Business sales, acquisitions, exits and investments are listed for discovery only. COLLABIZ does not arrange these transactions; talk to the Unite team and a licensed adviser.' : null,
      updatedAt: d?.updatedAt ?? null,
    };
  }

  /** A short signed link to one file, after the access check. */
  @Public()
  @Get('public/deals/:id/files/:fileId/url')
  async fileUrl(@OptionalCtx() ctx: RequestContext | null, @Param('id', ParseUUIDPipe) id: string, @Param('fileId', ParseUUIDPipe) fileId: string) {
    const r = await this.visible(id, ctx);
    const [f] = await this.db.select().from(dealFiles).where(and(eq(dealFiles.id, fileId), eq(dealFiles.opportunityId, id))).limit(1);
    if (!f) throw new NotFoundException('File not found');
    const insider = this.member(ctx, r.o.ownerOrgId) || this.moderator(ctx);
    const a = this.fileAccess(f, { signedIn: !!ctx, hasOrg: !!ctx?.orgId, insider, accepted: await this.acceptedInterest(id, ctx?.orgId) });
    if (!a.open) throw new ForbiddenException(a.need ?? 'You cannot open this file');
    if (ctx) await this.audit.record(ctx, { action: 'deal.file_opened', objectType: 'deal_file', objectId: f.id, after: { deal: r.o.code, kind: f.kind } });
    return { url: this.storage.signedUrl(f.objectKey, 300), fileName: f.fileName };
  }

  // ------------------------------------------------------------------ filling the dashboard (owner's admins, Unite team)
  @Put('deals/:id/dashboard')
  @HttpCode(200)
  async save(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(DealDashboardSchema)) b: z.infer<typeof DealDashboardSchema>) {
    const r = await this.editable(id, ctx);
    if (b.roi && isRegulatedCategory(r.b.category)) throw new BadRequestException('Return projections are not shown for business sales, acquisitions, exits or investments');
    if (b.roi && b.roi.monthlyRevenue < b.roi.monthlyCost) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { 'roi.monthlyCost': 'Monthly costs are higher than monthly revenue' } });
    const [had] = await this.db.select().from(dealDashboards).where(eq(dealDashboards.opportunityId, id)).limit(1);
    const set: Partial<Dash> = { updatedBy: ctx.userId, updatedAt: new Date() };
    if (b.roi !== undefined) {
      set.roi = b.roi;
      // New figures need a new check.
      if (JSON.stringify(b.roi) !== JSON.stringify(had?.roi ?? null)) { set.roiCheckedBy = null; set.roiCheckedAt = null; }
    }
    if (b.securities) set.securities = b.securities;
    if (b.market !== undefined) set.market = b.market ? { ...b.market, sources: b.market.sources ?? [] } : null;
    if (b.videos) set.videos = b.videos;
    if (b.expertAvailable !== undefined) set.expertAvailable = b.expertAvailable;
    if (had) await this.db.update(dealDashboards).set(set).where(eq(dealDashboards.opportunityId, id));
    else await this.db.insert(dealDashboards).values({ opportunityId: id, ...set });
    await this.audit.record(ctx, { action: 'deal.dashboard_updated', objectType: 'opportunity', objectId: id, after: { parts: Object.keys(b) } });
    return this.dashboard(ctx, id);
  }

  /** The Unite team marks the owner's return figures as checked against what the owner showed them. */
  @Post('deals/:id/dashboard/roi-check')
  @HttpCode(200)
  async checkRoi(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Only the Unite team can mark figures as checked');
    const r = await this.load(id);
    if (this.member(ctx, r.o.ownerOrgId) && !r.unite) throw new ForbiddenException('You cannot check your own business’s figures');
    const [d] = await this.db.select().from(dealDashboards).where(eq(dealDashboards.opportunityId, id)).limit(1);
    if (!d?.roi) throw new BadRequestException('There are no return figures to check');
    await this.db.update(dealDashboards).set({ roiCheckedBy: ctx.userId, roiCheckedAt: new Date() }).where(eq(dealDashboards.opportunityId, id));
    await this.audit.record(ctx, { action: 'deal.roi_checked', objectType: 'opportunity', objectId: id });
    return this.dashboard(ctx, id);
  }

  @Post('deals/:id/files')
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 } }))
  @HttpCode(201)
  async upload(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @UploadedFile() file: { buffer: Buffer; mimetype: string; originalname: string } | undefined, @Body() raw: Record<string, string>) {
    const r = await this.editable(id, ctx);
    const meta = FileMetaSchema.safeParse({ kind: raw.kind, title: raw.title, access: raw.access || undefined });
    if (!meta.success) throw new BadRequestException({ message: 'Check the highlighted fields', fields: Object.fromEntries(meta.error.issues.map((i) => [String(i.path[0]), i.message])) });
    if (!file) throw new BadRequestException('Attach a file');
    if (meta.data.kind === 'image' && !IMAGE.test(file.mimetype)) throw new BadRequestException('A picture must be a PNG, JPEG or WEBP file');
    const access = meta.data.kind === 'agreement' && meta.data.access === 'public' ? 'after_connect' : (meta.data.access ?? defaultFileAccess(meta.data.kind));
    const stored = await this.storage.put(file.buffer, file.mimetype, `deals/${id}`);
    const [f] = await this.db.insert(dealFiles).values({ opportunityId: id, kind: meta.data.kind, title: meta.data.title, fileName: file.originalname.slice(0, 200), objectKey: stored.key, sha256: stored.sha256, size: stored.size, mime: stored.mime, access, uploadedBy: ctx.userId }).returning();
    await this.audit.record(ctx, { action: 'deal.file_added', objectType: 'opportunity', objectId: id, after: { deal: r.o.code, kind: f.kind, access, sha256: f.sha256 } });
    return { id: f.id, kind: f.kind, title: f.title, access: f.access, size: f.size };
  }

  @Delete('deals/:id/files/:fileId')
  @HttpCode(200)
  async removeFile(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Param('fileId', ParseUUIDPipe) fileId: string) {
    await this.editable(id, ctx);
    const [f] = await this.db.delete(dealFiles).where(and(eq(dealFiles.id, fileId), eq(dealFiles.opportunityId, id))).returning();
    if (!f) throw new NotFoundException('File not found');
    await this.storage.remove(f.objectKey);
    await this.audit.record(ctx, { action: 'deal.file_removed', objectType: 'opportunity', objectId: id, after: { kind: f.kind, sha256: f.sha256 } });
    return { ok: true };
  }

  // ------------------------------------------------------------------ expert advice
  @Post('deals/:id/expert')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async askExpert(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(ExpertRequestSchema)) b: z.infer<typeof ExpertRequestSchema>) {
    const r = await this.visible(id, ctx);
    if (!live(r.b)) throw new BadRequestException('This deal is not open');
    if (this.member(ctx, r.o.ownerOrgId)) throw new BadRequestException('This is your own deal');
    const [d] = await this.db.select({ on: dealDashboards.expertAvailable }).from(dealDashboards).where(eq(dealDashboards.opportunityId, id)).limit(1);
    if (d && !d.on) throw new BadRequestException('Expert sessions are not offered for this deal');
    if (b.preferred.some((t) => new Date(t).getTime() < Date.now() + 30 * 60_000)) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { preferred: 'Choose times at least 30 minutes from now' } });
    const [open] = await this.db.select().from(dealExpertSessions).where(and(eq(dealExpertSessions.opportunityId, id), eq(dealExpertSessions.orgId, ctx.orgId!), inArray(dealExpertSessions.status, ['requested', 'scheduled']))).limit(1);
    if (open) throw new ConflictException(`You already have a session for this deal (${open.reference})`);
    const reference = `EXP-${new Date().getFullYear()}-${randomDigits(6)}`;
    const [s] = await this.db.insert(dealExpertSessions).values({ reference, opportunityId: id, orgId: ctx.orgId!, userId: ctx.userId, topic: b.topic, preferred: b.preferred }).returning();
    await this.audit.record(ctx, { action: 'deal.expert_requested', objectType: 'opportunity', objectId: id, after: { reference } });
    const [org] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, ctx.orgId!));
    await this.notifyStaff(`Expert session asked: ${r.o.code}`, `${org?.n ?? 'A business'} wants advice on “${r.o.title}”: ${b.topic}`, '/expert-sessions');
    return { id: s.id, reference, status: s.status, note: 'Request sent. The Unite team will choose a time and send you a U meet link.' };
  }

  @Get('admin/expert-sessions')
  async sessions(@Ctx() ctx: RequestContext, @Query('status') status = 'requested') {
    if (!this.moderator(ctx)) throw new ForbiddenException('Unite team only');
    const rows = await this.db.select({ s: dealExpertSessions, title: opportunities.title, code: opportunities.code, org: organizations.displayName, name: users.fullName, email: users.email })
      .from(dealExpertSessions).innerJoin(opportunities, eq(opportunities.id, dealExpertSessions.opportunityId)).innerJoin(organizations, eq(organizations.id, dealExpertSessions.orgId)).innerJoin(users, eq(users.id, dealExpertSessions.userId))
      .where(status === 'all' ? undefined : eq(dealExpertSessions.status, status)).orderBy(desc(dealExpertSessions.createdAt)).limit(200);
    return rows.map((x) => ({ id: x.s.id, reference: x.s.reference, dealId: x.s.opportunityId, deal: `${x.code} · ${x.title}`, organization: x.org, person: x.name, email: x.email, topic: x.s.topic, preferred: x.s.preferred,
      status: x.s.status, statusLabel: EXPERT_STATUS_LABELS[x.s.status], startsAt: x.s.startsAt, room: x.s.meetingId ? `/meetings/${x.s.meetingId}/room` : null, note: x.s.note, createdAt: x.s.createdAt }));
  }

  /** The Unite team picks a time: a U meet meeting is created for the person who asked and the expert. */
  @Post('admin/expert-sessions/:id/schedule')
  @HttpCode(200)
  async schedule(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) sid: string, @Body(body(ExpertScheduleSchema)) b: z.infer<typeof ExpertScheduleSchema>) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Unite team only');
    const [s] = await this.db.select().from(dealExpertSessions).where(eq(dealExpertSessions.id, sid)).limit(1);
    if (!s) throw new NotFoundException();
    if (s.status !== 'requested') throw new ConflictException('This session is already scheduled or closed');
    const start = new Date(b.startsAt);
    if (start.getTime() < Date.now()) throw new BadRequestException({ message: 'Check the highlighted fields', fields: { startsAt: 'Choose a time in the future' } });
    const r = await this.load(s.opportunityId);
    const expertOrg = ctx.orgId ?? ctx.memberships[0]?.organizationId;
    if (!expertOrg) throw new BadRequestException('Your account has no organisation to host the meeting');
    const m = await this.db.transaction(async (tx) => {
      const [m] = await tx.insert(meetings).values({ title: `Expert advice: ${r.o.title}`.slice(0, 200), agenda: s.topic, startsAt: start, endsAt: new Date(start.getTime() + b.minutes * 60_000), organizerUserId: ctx.userId, organizerOrgId: expertOrg, roomKey: randomToken(12) }).returning();
      await tx.insert(meetingAttendees).values([{ meetingId: m.id, userId: ctx.userId, organizationId: expertOrg, rsvp: 'accepted' }, ...(s.userId !== ctx.userId ? [{ meetingId: m.id, userId: s.userId, organizationId: s.orgId }] : [])]);
      await tx.update(dealExpertSessions).set({ status: 'scheduled', meetingId: m.id, startsAt: start, expertUserId: ctx.userId, note: b.note ?? null }).where(eq(dealExpertSessions.id, sid));
      return m;
    });
    await this.audit.record(ctx, { action: 'deal.expert_scheduled', objectType: 'opportunity', objectId: s.opportunityId, after: { reference: s.reference, startsAt: start } });
    const when = start.toLocaleString('en-IN', { timeZone: 'Asia/Kolkata', weekday: 'short', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });
    await this.notifyOrg(s.orgId, `Expert session booked: ${when}`, `The Unite team will meet you online about “${r.o.title}” (${s.reference}). Join from the deal page or your meetings.`, `/meetings/${m.id}/room`);
    return { id: sid, status: 'scheduled', room: `/meetings/${m.id}/room`, startsAt: start };
  }

  @Post('admin/expert-sessions/:id/close')
  @HttpCode(200)
  async closeSession(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) sid: string, @Body(body(ExpertCloseSchema)) b: z.infer<typeof ExpertCloseSchema>) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Unite team only');
    const [s] = await this.db.update(dealExpertSessions).set({ status: b.status, ...(b.note ? { note: b.note } : {}) }).where(and(eq(dealExpertSessions.id, sid), inArray(dealExpertSessions.status, ['requested', 'scheduled']))).returning();
    if (!s) throw new ConflictException('This session is already closed');
    if (s.meetingId) await this.db.update(meetings).set({ status: b.status === 'done' ? 'completed' : 'cancelled' }).where(eq(meetings.id, s.meetingId));
    await this.audit.record(ctx, { action: `deal.expert_${b.status}`, objectType: 'opportunity', objectId: s.opportunityId, after: { reference: s.reference } });
    if (b.status === 'cancelled') await this.notifyOrg(s.orgId, `Expert session ${s.reference} cancelled`, b.note ?? 'The Unite team cancelled this session. Ask again from the deal page.', `/deals/${s.opportunityId}`);
    return { id: sid, status: s.status };
  }
}
