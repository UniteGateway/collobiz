/**
 * Unite Solar — HT consumer leads (confidential). Tested in test/ht-leads.e2e.ts.
 *
 * Two locks on every data request: an active grant from a Unite administrator (role and circles) and a short-lived
 * unlock obtained with the module password (sent as the X-HT-Unlock header). Personal fields are encrypted at rest;
 * phone and e-mail are masked until "Show contact" (logged, with a reason). Every list, view, reveal, import and
 * change is written to an append-only access log. There is no bulk export.
 */
import { BadRequestException, Body, Controller, ForbiddenException, Get, HttpCode, HttpException, HttpStatus, Injectable, Module, NotFoundException, Param, ParseUUIDPipe, Patch, Post, Put, Query, Req, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiConsumes, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Request } from 'express';
import { and, asc, count, desc, eq, gt, gte, inArray, isNull, lte, or, sql, type SQL } from 'drizzle-orm';
import { createHmac } from 'node:crypto';
import { z } from 'zod';
import {
  DEFAULT_HT_SETTINGS, HT_EXISTING_SOLAR, HT_LEAD_STATUSES, HT_SEGMENTS, HtSettingsSchema, HtVisitOutcomeSchema, HtVisitSchema, htEstimate, htMonthlyKwh, htProposal, htSegment, maskTail,
  type HtSegment, type HtSettings,
} from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import { htAccessGrants, htAccessLog, htConsumers, htImportBatches, htProposals, htUnlocks, htVault, htVisits, users } from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, type RequestContext } from '../../common/context';
import { decryptField, encryptField, hashPassword, randomToken, sha256, verifyPassword } from '../../common/crypto';
import { MAX_UPLOAD_BYTES } from '../../common/adapters';
import { readTable } from '../../common/sheets';
import { config } from '../../config';
import { SolarModule, SolarService } from '../solar/solar.controller';

type Grant = typeof htAccessGrants.$inferSelect;
type Consumer = typeof htConsumers.$inferSelect;
const isStaff = (ctx: RequestContext) => ctx.platformRoles.some((r) => r === 'super_admin' || r === 'unite_admin');
const dec = (v: string | null) => (v ? decryptField(v) : null);
const enc = (v: string | null | undefined) => (v ? encryptField(v) : null);
const keyedHash = (scno: string) => createHmac('sha256', config().FIELD_ENCRYPTION_KEY).update(`ht-scno:${scno.trim().toUpperCase()}`).digest('hex');
const num = (v: unknown) => { if (v == null || v === '') return null; const n = Number(String(v).replace(/,/g, '')); return Number.isFinite(n) ? n : null; };
const PASSWORD_MIN = 12;

@Injectable()
export class HtService {
  constructor(@InjectDb() private db: Db, private solar: SolarService) {}

  async vault() {
    const [v] = await this.db.select().from(htVault).where(eq(htVault.id, 1));
    return v ?? null;
  }
  async settings(): Promise<HtSettings> {
    const v = await this.vault();
    const parsed = HtSettingsSchema.partial().safeParse(v?.settings ?? {});
    return { ...DEFAULT_HT_SETTINGS, ...(parsed.success ? parsed.data : {}) } as HtSettings;
  }
  async log(ctx: RequestContext, action: string, consumerId: string | null, detail?: Record<string, unknown>) {
    await this.db.insert(htAccessLog).values({ userId: ctx.userId, action, consumerId, detail: detail ?? null, ip: ctx.ip ?? null });
  }
  async grant(ctx: RequestContext): Promise<Grant | null> {
    const [g] = await this.db.select().from(htAccessGrants).where(and(eq(htAccessGrants.userId, ctx.userId), isNull(htAccessGrants.revokedAt), or(isNull(htAccessGrants.expiresAt), gt(htAccessGrants.expiresAt, new Date()))))
      .orderBy(desc(htAccessGrants.createdAt)).limit(1);
    if (g) return g;
    // Unite administrators manage the module; they still need the password to see data.
    return isStaff(ctx) ? { id: 'staff', userId: ctx.userId, role: 'manager', circles: [], grantedBy: ctx.userId, expiresAt: null, revokedAt: null, createdAt: new Date() } : null;
  }
  /** Both locks: a grant and a valid unlock token. */
  async gate(ctx: RequestContext, req: Request): Promise<Grant> {
    const g = await this.grant(ctx);
    if (!g) throw new ForbiddenException('You do not have access to HT leads. Ask a Unite administrator.');
    const token = String(req.headers['x-ht-unlock'] ?? '');
    if (!token) throw new HttpException({ statusCode: 423, message: 'Enter the HT leads password to continue', code: 'HT_LOCKED' }, 423);
    const [u] = await this.db.select({ id: htUnlocks.id }).from(htUnlocks).where(and(eq(htUnlocks.userId, ctx.userId), eq(htUnlocks.tokenHash, sha256(token)), eq(htUnlocks.ok, true), gt(htUnlocks.expiresAt, new Date()))).limit(1);
    if (!u) throw new HttpException({ statusCode: 423, message: 'Your HT leads session has ended — enter the password again', code: 'HT_LOCKED' }, 423);
    return g;
  }
  circleFilter(g: Grant): SQL | undefined { return g.circles.length ? inArray(htConsumers.circle, g.circles) : undefined; }
  async load(g: Grant, id: string) {
    const [c] = await this.db.select().from(htConsumers).where(and(eq(htConsumers.id, id), this.circleFilter(g)));
    if (!c) throw new NotFoundException('Consumer not found');
    return c;
  }
  /** Segment expression in SQL (same rules as htSegment), for filtering and counts. */
  segmentSql(s: HtSettings) {
    const monthly = s.salesPeriod === 'annual' ? sql`(${htConsumers.energySales} / 12.0)` : sql`${htConsumers.energySales}`;
    return sql<string>`case when coalesce(${htConsumers.cmdKva}, 0) >= ${s.openAccessMinKva} then 'open_access'
      when ${s.leasingGovt} and ${htConsumers.govt} then 'leasing'
      when coalesce(${monthly}, 0) >= ${s.leasingMinMonthlyKwh} then 'leasing' else 'rooftop_epc' end`;
  }
  facts(c: Consumer, s: HtSettings) { return { cmdKva: c.cmdKva, monthlyKwh: htMonthlyKwh(c.energySales, s), govt: c.govt, category: c.category }; }
  async yieldTg() { const cfg = await this.solar.config(); return { cfg, yieldKwhPerKwp: cfg.yieldByState['IN-TG'] ?? cfg.defaultYield }; }
}

const ListQuery = z.object({ circle: z.string().max(60).optional(), segment: z.enum(HT_SEGMENTS).optional(), category: z.coerce.number().int().optional(), status: z.enum(HT_LEAD_STATUSES).optional(),
  industry: z.string().max(80).optional(), scno: z.string().max(40).optional(), minCmd: z.coerce.number().optional(), maxCmd: z.coerce.number().optional(), mine: z.enum(['1']).optional(),
  existingSolar: z.enum(HT_EXISTING_SOLAR).optional(), page: z.coerce.number().int().min(1).max(1000).default(1) });
const ConsumerPatch = z.object({ status: z.enum(HT_LEAD_STATUSES).optional(), assignedTo: z.string().uuid().nullable().optional(),
  lat: z.number().min(-90).max(90).nullable().optional(), lng: z.number().min(-180).max(180).nullable().optional(),
  existingSolar: z.enum(HT_EXISTING_SOLAR).optional(), existingSolarKw: z.number().min(0).max(1e6).nullable().optional(), roofAreaSqm: z.number().min(0).max(1e7).nullable().optional() });
const ProposalBody = z.object({ segment: z.enum(HT_SEGMENTS).optional(), kwp: z.number().min(1).max(1_000_000).optional(), energyCharge: z.number().min(0).max(50).nullable().optional() });
const GrantBody = z.object({ email: z.string().email(), role: z.enum(['viewer', 'agent', 'manager']), circles: z.array(z.string().trim().min(2).max(60)).max(40).default([]), expiresAt: z.string().datetime({ offset: true }).optional() });

@ApiTags('ht-leads')
@Controller()
export class HtLeadsController {
  constructor(@InjectDb() private db: Db, private svc: HtService) {}

  // ---------------------------------------------------------------- unlock
  @Get('ht/status')
  async status(@Ctx() ctx: RequestContext) {
    const g = await this.svc.grant(ctx); const v = await this.svc.vault();
    return { access: !!g, role: g?.role ?? null, circles: g?.circles ?? [], passwordSet: !!v?.passwordHash, unlockHours: (await this.svc.settings()).unlockHours };
  }

  @Post('ht/unlock')
  @HttpCode(200)
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  async unlock(@Ctx() ctx: RequestContext, @Body(body(z.object({ password: z.string().min(1).max(200) }))) b: { password: string }) {
    const g = await this.svc.grant(ctx);
    if (!g) throw new ForbiddenException('You do not have access to HT leads. Ask a Unite administrator.');
    const v = await this.svc.vault();
    if (!v?.passwordHash) throw new BadRequestException('The HT leads password has not been set yet');
    const since = new Date(Date.now() - 15 * 60_000);
    const [{ n }] = await this.db.select({ n: count() }).from(htUnlocks).where(and(eq(htUnlocks.userId, ctx.userId), eq(htUnlocks.ok, false), gte(htUnlocks.createdAt, since)));
    if (n >= 5) throw new HttpException('Too many wrong attempts — wait 15 minutes', HttpStatus.TOO_MANY_REQUESTS);
    if (!(await verifyPassword(b.password, v.passwordHash))) {
      await this.db.insert(htUnlocks).values({ userId: ctx.userId, ok: false, ip: ctx.ip ?? null });
      await this.svc.log(ctx, 'unlock_failed', null);
      throw new ForbiddenException('Wrong password');
    }
    const token = randomToken(32);
    const hours = (await this.svc.settings()).unlockHours;
    const expiresAt = new Date(Date.now() + hours * 3600_000);
    await this.db.insert(htUnlocks).values({ userId: ctx.userId, ok: true, tokenHash: sha256(token), expiresAt, ip: ctx.ip ?? null });
    await this.svc.log(ctx, 'unlock', null, { hours });
    return { token, expiresAt };
  }

  @Post('ht/lock')
  @HttpCode(200)
  async lock(@Ctx() ctx: RequestContext, @Req() req: Request) {
    const token = String(req.headers['x-ht-unlock'] ?? '');
    if (token) await this.db.update(htUnlocks).set({ expiresAt: new Date() }).where(and(eq(htUnlocks.userId, ctx.userId), eq(htUnlocks.tokenHash, sha256(token))));
    return { locked: true };
  }

  // ---------------------------------------------------------------- data
  @Get('ht/summary')
  async summary(@Ctx() ctx: RequestContext, @Req() req: Request) {
    const g = await this.svc.gate(ctx, req); const s = await this.svc.settings();
    const seg = this.svc.segmentSql(s);
    const where = this.svc.circleFilter(g);
    const [bySeg, byStatus, byCircle, [{ total }], visitsDue] = await Promise.all([
      this.db.select({ k: seg, n: count() }).from(htConsumers).where(where).groupBy(sql`1`), // by position: the parameterised CASE is not matched textually
      this.db.select({ k: htConsumers.status, n: count() }).from(htConsumers).where(where).groupBy(htConsumers.status),
      this.db.select({ k: htConsumers.circle, n: count() }).from(htConsumers).where(where).groupBy(htConsumers.circle).orderBy(asc(htConsumers.circle)),
      this.db.select({ total: count() }).from(htConsumers).where(where),
      this.db.select({ n: count() }).from(htVisits).where(and(eq(htVisits.agentUserId, ctx.userId), eq(htVisits.status, 'scheduled'))),
    ]);
    const [last] = await this.db.select().from(htImportBatches).orderBy(desc(htImportBatches.createdAt)).limit(1);
    return { total: Number(total), bySegment: Object.fromEntries(bySeg.map((x) => [x.k, Number(x.n)])), byStatus: Object.fromEntries(byStatus.map((x) => [x.k, Number(x.n)])),
      circles: byCircle.map((x) => ({ circle: x.k, count: Number(x.n) })), myScheduledVisits: Number(visitsDue[0]?.n ?? 0), lastImport: last ? { at: last.createdAt, rows: last.rows, source: last.source } : null, role: g.role };
  }

  @Get('ht/consumers')
  async list(@Ctx() ctx: RequestContext, @Req() req: Request, @Query() raw: Record<string, string>) {
    const g = await this.svc.gate(ctx, req); const s = await this.svc.settings();
    const q = ListQuery.parse(raw);
    const seg = this.svc.segmentSql(s);
    const where = and(this.svc.circleFilter(g), q.circle ? eq(htConsumers.circle, q.circle) : undefined, q.category != null ? eq(htConsumers.category, q.category) : undefined,
      q.status ? eq(htConsumers.status, q.status) : undefined, q.industry ? sql`${htConsumers.industryType} ilike ${'%' + q.industry + '%'}` : undefined,
      q.scno ? eq(htConsumers.scnoHash, keyedHash(q.scno)) : undefined, q.minCmd != null ? gte(htConsumers.cmdKva, q.minCmd) : undefined, q.maxCmd != null ? lte(htConsumers.cmdKva, q.maxCmd) : undefined,
      q.mine ? eq(htConsumers.assignedTo, ctx.userId) : undefined, q.existingSolar ? eq(htConsumers.existingSolar, q.existingSolar) : undefined,
      q.segment ? sql`${seg} = ${q.segment}` : undefined);
    const per = 50;
    const [rows, [{ total }]] = await Promise.all([
      this.db.select({ c: htConsumers, seg, assignee: users.fullName }).from(htConsumers).leftJoin(users, eq(users.id, htConsumers.assignedTo)).where(where)
        .orderBy(desc(htConsumers.cmdKva), asc(htConsumers.id)).limit(per).offset((q.page - 1) * per),
      this.db.select({ total: count() }).from(htConsumers).where(where),
    ]);
    await this.svc.log(ctx, 'list', null, { filters: { ...q, scno: q.scno ? '(searched)' : undefined }, results: Number(total), page: q.page });
    return { total: Number(total), page: q.page, perPage: per, items: rows.map(({ c, seg: sg, assignee }) => ({
      id: c.id, name: dec(c.nameEnc), category: c.category, voltageKv: c.voltageKv, cmdKva: c.cmdKva, govt: c.govt, industryType: c.industryType, monthlyKwh: htMonthlyKwh(c.energySales, s),
      circle: c.circle, division: c.division, section: c.section, segment: sg as HtSegment, status: c.status, assignee, existingSolar: c.existingSolar, located: c.lat != null })) };
  }

  @Get('ht/consumers/:id')
  async one(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string) {
    const g = await this.svc.gate(ctx, req); const s = await this.svc.settings();
    const c = await this.svc.load(g, id);
    const facts = this.svc.facts(c, s);
    const sg = htSegment(facts, s);
    const { yieldKwhPerKwp } = await this.svc.yieldTg();
    const [visits, proposals, [assignee]] = await Promise.all([
      this.db.select({ v: htVisits, agent: users.fullName }).from(htVisits).innerJoin(users, eq(users.id, htVisits.agentUserId)).where(eq(htVisits.consumerId, id)).orderBy(desc(htVisits.scheduledAt)),
      this.db.select().from(htProposals).where(eq(htProposals.consumerId, id)).orderBy(desc(htProposals.createdAt)),
      c.assignedTo ? this.db.select({ name: users.fullName }).from(users).where(eq(users.id, c.assignedTo)) : Promise.resolve([] as { name: string }[]),
    ]);
    await this.svc.log(ctx, 'view', id);
    const phone = dec(c.phoneEnc), email = dec(c.emailEnc);
    return {
      id: c.id, scno: dec(c.scnoEnc), name: dec(c.nameEnc), address: dec(c.addressEnc), phoneMasked: maskTail(phone), emailMasked: email ? `${maskTail(email.split('@')[0], 2)}@${email.split('@')[1] ?? ''}` : '',
      hasPhone: !!phone, hasEmail: !!email, category: c.category, categoryName: s.categoryNames[String(c.category)] ?? null, voltageKv: c.voltageKv, cmdKva: c.cmdKva, govt: c.govt, industryType: c.industryType,
      energySales: c.energySales, demandRaw: c.demandRaw, circle: c.circle, division: c.division, section: c.section,
      lat: c.lat, lng: c.lng, existingSolar: c.existingSolar, existingSolarKw: c.existingSolarKw, roofAreaSqm: c.roofAreaSqm, status: c.status, assignedTo: c.assignedTo, assignee: assignee?.name ?? null,
      segment: sg.segment, segmentReasons: sg.reasons, greenOpenAccess: sg.greenOpenAccess, estimate: htEstimate(facts, sg.segment, s, yieldKwhPerKwp), yieldKwhPerKwp,
      energyCharge: s.tariffByCategory[String(c.category)] ?? null, salesPeriod: s.salesPeriod,
      visits: visits.map(({ v, agent }) => ({ ...v, agent })), proposals, role: g.role, satelliteTileUrl: process.env.HT_SATELLITE_TILE_URL ?? null,
    };
  }

  /** Full phone and e-mail, with a reason; logged. Viewers cannot; agents only for consumers assigned to them or with their visit. */
  @Post('ht/consumers/:id/contact')
  @HttpCode(200)
  async contact(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ reason: z.string().trim().min(5).max(300) }))) b: { reason: string }) {
    const g = await this.svc.gate(ctx, req);
    const c = await this.svc.load(g, id);
    if (g.role === 'viewer') throw new ForbiddenException('Viewers cannot see contact details');
    if (g.role === 'agent' && c.assignedTo !== ctx.userId) {
      const [v] = await this.db.select({ id: htVisits.id }).from(htVisits).where(and(eq(htVisits.consumerId, id), eq(htVisits.agentUserId, ctx.userId))).limit(1);
      if (!v) throw new ForbiddenException('Contact details are shown for consumers assigned to you or with your visit');
    }
    await this.svc.log(ctx, 'reveal_contact', id, { reason: b.reason });
    return { phone: dec(c.phoneEnc), email: dec(c.emailEnc) };
  }

  @Patch('ht/consumers/:id')
  async patch(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string, @Body(body(ConsumerPatch)) b: z.infer<typeof ConsumerPatch>) {
    const g = await this.svc.gate(ctx, req);
    const c = await this.svc.load(g, id);
    if (g.role === 'viewer') throw new ForbiddenException('Viewers cannot change leads');
    if (b.assignedTo !== undefined && g.role !== 'manager') throw new ForbiddenException('Only managers assign leads');
    if (b.assignedTo) { const t = await this.svc.grant({ ...ctx, userId: b.assignedTo, platformRoles: [] } as RequestContext); if (!t) throw new BadRequestException('Assign only to people with HT access'); }
    if (g.role === 'agent' && c.assignedTo && c.assignedTo !== ctx.userId) throw new ForbiddenException('This lead is assigned to someone else');
    const [u] = await this.db.update(htConsumers).set({ ...b, updatedAt: new Date() }).where(eq(htConsumers.id, id)).returning({ id: htConsumers.id, status: htConsumers.status });
    await this.svc.log(ctx, 'update', id, { fields: Object.keys(b) });
    return u;
  }

  // ---------------------------------------------------------------- visits
  @Post('ht/consumers/:id/visits')
  @HttpCode(201)
  async schedule(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string, @Body(body(HtVisitSchema)) b: z.infer<typeof HtVisitSchema>) {
    const g = await this.svc.gate(ctx, req);
    await this.svc.load(g, id);
    if (g.role === 'viewer') throw new ForbiddenException('Viewers cannot schedule visits');
    const agent = b.agentUserId ?? ctx.userId;
    if (agent !== ctx.userId && g.role !== 'manager') throw new ForbiddenException('Only managers schedule visits for others');
    if (agent !== ctx.userId && !(await this.svc.grant({ ...ctx, userId: agent, platformRoles: [] } as RequestContext))) throw new BadRequestException('Schedule only people with HT access');
    const [v] = await this.db.insert(htVisits).values({ consumerId: id, scheduledAt: new Date(b.scheduledAt), agentUserId: agent, notes: b.notes ?? null, createdBy: ctx.userId }).returning();
    await this.db.update(htConsumers).set({ status: 'visit_scheduled', assignedTo: agent, updatedAt: new Date() }).where(and(eq(htConsumers.id, id), inArray(htConsumers.status, ['new', 'visit_scheduled'])));
    await this.svc.log(ctx, 'visit', id, { scheduledAt: b.scheduledAt, agent });
    return v;
  }

  @Patch('ht/visits/:id')
  async outcome(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string, @Body(body(HtVisitOutcomeSchema)) b: z.infer<typeof HtVisitOutcomeSchema>) {
    const g = await this.svc.gate(ctx, req);
    const [v] = await this.db.select().from(htVisits).where(eq(htVisits.id, id));
    if (!v) throw new NotFoundException('Visit not found');
    await this.svc.load(g, v.consumerId);
    if (v.agentUserId !== ctx.userId && g.role !== 'manager') throw new ForbiddenException('Only the visiting agent or a manager records the outcome');
    const [u] = await this.db.update(htVisits).set({ status: b.status, outcome: b, updatedAt: new Date() }).where(eq(htVisits.id, id)).returning();
    if (b.status === 'completed') {
      await this.db.update(htConsumers).set({ status: 'visited', updatedAt: new Date(),
        ...(b.existingSolar ? { existingSolar: b.existingSolar } : {}), ...(b.existingSolarKw !== undefined ? { existingSolarKw: b.existingSolarKw } : {}),
        ...(b.roofAreaSqm !== undefined ? { roofAreaSqm: b.roofAreaSqm } : {}), ...(b.lat != null && b.lng != null ? { lat: b.lat, lng: b.lng } : {}),
        ...(b.interest === 'none' ? { status: 'not_interested' } : {}) }).where(eq(htConsumers.id, v.consumerId));
    }
    await this.svc.log(ctx, 'visit_outcome', v.consumerId, { status: b.status });
    return u;
  }

  @Get('ht/visits')
  async visits(@Ctx() ctx: RequestContext, @Req() req: Request, @Query('all') all?: string) {
    const g = await this.svc.gate(ctx, req);
    const rows = await this.db.select({ v: htVisits, agent: users.fullName, name: htConsumers.nameEnc, circle: htConsumers.circle, cmd: htConsumers.cmdKva })
      .from(htVisits).innerJoin(htConsumers, eq(htConsumers.id, htVisits.consumerId)).innerJoin(users, eq(users.id, htVisits.agentUserId))
      .where(and(all === '1' && g.role === 'manager' ? undefined : eq(htVisits.agentUserId, ctx.userId), this.svc.circleFilter(g), gte(htVisits.scheduledAt, new Date(Date.now() - 30 * 86400_000))))
      .orderBy(asc(htVisits.scheduledAt)).limit(300);
    await this.svc.log(ctx, 'list_visits', null, { count: rows.length });
    return rows.map((r) => ({ ...r.v, agent: r.agent, name: dec(r.name), circle: r.circle, cmdKva: r.cmd }));
  }

  @Get('ht/team')
  async team(@Ctx() ctx: RequestContext, @Req() req: Request) {
    await this.svc.gate(ctx, req);
    const rows = await this.db.select({ id: users.id, name: users.fullName, role: htAccessGrants.role }).from(htAccessGrants).innerJoin(users, eq(users.id, htAccessGrants.userId))
      .where(and(isNull(htAccessGrants.revokedAt), or(isNull(htAccessGrants.expiresAt), gt(htAccessGrants.expiresAt, new Date()))));
    return rows;
  }

  // ---------------------------------------------------------------- proposals
  @Post('ht/consumers/:id/proposals')
  @HttpCode(201)
  async propose(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string, @Body(body(ProposalBody)) b: z.infer<typeof ProposalBody>) {
    const g = await this.svc.gate(ctx, req); const s = await this.svc.settings();
    if (g.role === 'viewer') throw new ForbiddenException('Viewers cannot create proposals');
    const c = await this.svc.load(g, id);
    const facts = this.svc.facts(c, s);
    const segment = b.segment ?? htSegment(facts, s).segment;
    const { cfg, yieldKwhPerKwp } = await this.svc.yieldTg();
    const est = htEstimate(facts, segment, s, yieldKwhPerKwp);
    const kwp = b.kwp ?? est.kwp;
    if (!kwp) throw new BadRequestException('No consumption in the record to size the plant — enter the size (kWp)');
    const rate = (cfg.epcRates.find((r) => kwp <= r.upToKw) ?? cfg.epcRates[cfg.epcRates.length - 1]).perWp / 100;
    const inputs = { segment, kwp, yieldKwhPerKwp, degradationPct: cfg.degradationBps / 10_000, years: 25, epcPerWp: rate, gstPct: cfg.gstBps / 10_000,
      energyCharge: b.energyCharge !== undefined ? b.energyCharge : s.tariffByCategory[String(c.category)] ?? null, tariffEscalationPct: cfg.tariffEscalationBps / 10_000,
      leasingDiscount: s.leasingDiscount, openAccessTariff: s.openAccessTariff, openAccessChargesPerKwh: s.openAccessChargesPerKwh, annualConsumptionKwh: est.annualKwh };
    const summary = htProposal(inputs);
    const [p] = await this.db.insert(htProposals).values({ consumerId: id, segment, inputs, summary, createdBy: ctx.userId }).returning();
    await this.db.update(htConsumers).set({ status: 'proposal_sent', updatedAt: new Date() }).where(and(eq(htConsumers.id, id), inArray(htConsumers.status, ['new', 'visit_scheduled', 'visited'])));
    await this.svc.log(ctx, 'proposal', id, { proposalId: p.id, segment, kwp });
    return p;
  }

  @Get('ht/proposals/:id')
  async proposal(@Ctx() ctx: RequestContext, @Req() req: Request, @Param('id', ParseUUIDPipe) id: string) {
    const g = await this.svc.gate(ctx, req);
    const [p] = await this.db.select().from(htProposals).where(eq(htProposals.id, id));
    if (!p) throw new NotFoundException('Proposal not found');
    const c = await this.svc.load(g, p.consumerId);
    const [me] = await this.db.select({ name: users.fullName }).from(users).where(eq(users.id, ctx.userId));
    await this.svc.log(ctx, 'proposal_view', c.id, { proposalId: id });
    return { ...p, consumer: { name: dec(c.nameEnc), address: dec(c.addressEnc), circle: c.circle, category: c.category, cmdKva: c.cmdKva, industryType: c.industryType }, preparedBy: me?.name ?? null };
  }

  // ---------------------------------------------------------------- administrators
  private staff(ctx: RequestContext) { if (!isStaff(ctx)) throw new ForbiddenException('Unite administrators only'); }

  @Put('admin/ht/password')
  async setPassword(@Ctx() ctx: RequestContext, @Body(body(z.object({ password: z.string().min(PASSWORD_MIN, `Use at least ${PASSWORD_MIN} characters`).max(200) }))) b: { password: string }) {
    this.staff(ctx);
    const hash = await hashPassword(b.password);
    await this.db.insert(htVault).values({ id: 1, passwordHash: hash, passwordSetBy: ctx.userId, passwordSetAt: new Date() })
      .onConflictDoUpdate({ target: htVault.id, set: { passwordHash: hash, passwordSetBy: ctx.userId, passwordSetAt: new Date(), updatedAt: new Date() } });
    // A new password ends every open session.
    await this.db.update(htUnlocks).set({ expiresAt: new Date() }).where(gt(htUnlocks.expiresAt, new Date()));
    await this.svc.log(ctx, 'password', null);
    return { set: true };
  }

  @Get('admin/ht')
  async adminOverview(@Ctx() ctx: RequestContext) {
    this.staff(ctx);
    const v = await this.svc.vault();
    const grants = await this.db.select({ g: htAccessGrants, name: users.fullName, email: users.email }).from(htAccessGrants).innerJoin(users, eq(users.id, htAccessGrants.userId)).where(isNull(htAccessGrants.revokedAt)).orderBy(desc(htAccessGrants.createdAt));
    const batches = await this.db.select().from(htImportBatches).orderBy(desc(htImportBatches.createdAt)).limit(10);
    const [{ total }] = await this.db.select({ total: count() }).from(htConsumers);
    return { passwordSet: !!v?.passwordHash, passwordSetAt: v?.passwordSetAt ?? null, settings: await this.svc.settings(), consumers: Number(total), batches,
      grants: grants.map(({ g, name, email }) => ({ ...g, name, email })) };
  }

  @Put('admin/ht/settings')
  async setSettings(@Ctx() ctx: RequestContext, @Body(body(HtSettingsSchema)) b: HtSettings) {
    this.staff(ctx);
    const stored = b as unknown as Record<string, unknown>;
    await this.db.insert(htVault).values({ id: 1, settings: stored }).onConflictDoUpdate({ target: htVault.id, set: { settings: stored, updatedAt: new Date() } });
    await this.svc.log(ctx, 'settings', null, { keys: Object.keys(b) });
    return b;
  }

  @Post('admin/ht/grants')
  @HttpCode(201)
  async addGrant(@Ctx() ctx: RequestContext, @Body(body(GrantBody)) b: z.infer<typeof GrantBody>) {
    this.staff(ctx);
    const [u] = await this.db.select({ id: users.id }).from(users).where(sql`lower(${users.email}) = lower(${b.email})`);
    if (!u) throw new NotFoundException('No COLLABIZ account with that e-mail — the person must register first');
    await this.db.update(htAccessGrants).set({ revokedAt: new Date() }).where(and(eq(htAccessGrants.userId, u.id), isNull(htAccessGrants.revokedAt)));
    const [g] = await this.db.insert(htAccessGrants).values({ userId: u.id, role: b.role, circles: b.circles, grantedBy: ctx.userId, expiresAt: b.expiresAt ? new Date(b.expiresAt) : null }).returning();
    await this.svc.log(ctx, 'grant', null, { userId: u.id, role: b.role, circles: b.circles });
    return g;
  }

  @Post('admin/ht/grants/:id/revoke')
  @HttpCode(200)
  async revoke(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    this.staff(ctx);
    const [g] = await this.db.update(htAccessGrants).set({ revokedAt: new Date() }).where(eq(htAccessGrants.id, id)).returning();
    if (!g) throw new NotFoundException();
    await this.db.update(htUnlocks).set({ expiresAt: new Date() }).where(and(eq(htUnlocks.userId, g.userId), gt(htUnlocks.expiresAt, new Date())));
    await this.svc.log(ctx, 'revoke', null, { userId: g.userId });
    return { revoked: true };
  }

  /** Import the DISCOM HT file (.xlsx or .csv). Needs an administrator who has also unlocked the module. */
  @Post('admin/ht/import')
  @HttpCode(201)
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 } }))
  async import(@Ctx() ctx: RequestContext, @Req() req: Request, @UploadedFile() file: { buffer: Buffer; mimetype: string; originalname: string } | undefined, @Body() b: { source?: string }) {
    this.staff(ctx);
    await this.svc.gate(ctx, req);
    if (!file) throw new BadRequestException('Choose the HT consumer file (.xlsx or .csv)');
    const rows = await readTable(file);
    const hi = rows.findIndex((r) => r.some((c) => c.trim().toUpperCase() === 'SCNO'));
    if (hi < 0) throw new BadRequestException('Column SCNO not found — use the DISCOM HT export (SCNO, NAME, CAT, VOLTAGE, CMD, …)');
    const head = rows[hi].map((h) => h.trim().toUpperCase());
    const col = (...names: string[]) => head.findIndex((h) => names.includes(h));
    const ix = { scno: col('SCNO'), name: col('NAME'), cat: col('CAT', 'CATEGORY'), volt: col('VOLTAGE'), cmd: col('CMD'), serv: col('SERV_TYPE'), ind: col('INDUSTY_TYPE', 'INDUSTRY_TYPE'),
      sales: col('ENERGY_SALES'), demand: col('DEMAND'), addr: col('ADDRESS'), phone: col('PHONENO', 'PHONE'), email: col('EMAILID', 'EMAIL'), cir: col('CIR_NAME', 'CIRCLE'), div: col('DIV_NAME', 'DIVISION'), sec: col('SEC_NAME', 'SECTION') };
    if (ix.name < 0) throw new BadRequestException('Column NAME not found');
    const [batch] = await this.db.insert(htImportBatches).values({ fileName: file.originalname.slice(0, 200), source: (b.source ?? 'DISCOM HT export').slice(0, 120), rows: 0, added: 0, updated: 0, rejected: 0, importedBy: ctx.userId }).returning();
    const at = (r: string[], i: number) => (i >= 0 ? (r[i] ?? '').trim() : '');
    let added = 0, updated = 0, rejected = 0;
    const data = rows.slice(hi + 1).filter((r) => r.some((c) => c.trim()));
    for (let k = 0; k < data.length; k += 500) {
      const chunk = data.slice(k, k + 500).flatMap((r) => {
        const scno = at(r, ix.scno), name = at(r, ix.name);
        if (!scno || !name) { rejected++; return []; }
        const email = at(r, ix.email).toLowerCase();
        return [{ scnoHash: keyedHash(scno), scnoEnc: encryptField(scno), nameEnc: encryptField(name), addressEnc: enc(at(r, ix.addr)), phoneEnc: enc(at(r, ix.phone).replace(/\.0$/, '')), emailEnc: enc(/@/.test(email) ? email : ''),
          category: num(at(r, ix.cat)), voltageKv: num(at(r, ix.volt)), cmdKva: num(at(r, ix.cmd)), govt: at(r, ix.serv).toUpperCase() === 'G', industryType: at(r, ix.ind) || null,
          energySales: num(at(r, ix.sales)), demandRaw: num(at(r, ix.demand)), circle: at(r, ix.cir) || null, division: at(r, ix.div) || null, section: at(r, ix.sec) || null, batchId: batch.id }];
      });
      if (!chunk.length) continue;
      const res = await this.db.insert(htConsumers).values(chunk).onConflictDoUpdate({ target: htConsumers.scnoHash, set: {
        nameEnc: sql`excluded.name_enc`, addressEnc: sql`excluded.address_enc`, phoneEnc: sql`excluded.phone_enc`, emailEnc: sql`excluded.email_enc`, category: sql`excluded.category`, voltageKv: sql`excluded.voltage_kv`,
        cmdKva: sql`excluded.cmd_kva`, govt: sql`excluded.govt`, industryType: sql`excluded.industry_type`, energySales: sql`excluded.energy_sales`, demandRaw: sql`excluded.demand_raw`,
        circle: sql`excluded.circle`, division: sql`excluded.division`, section: sql`excluded.section`, batchId: sql`excluded.batch_id`, updatedAt: new Date() } })
        .returning({ inserted: sql<boolean>`(xmax = 0)` });
      for (const x of res) { if (x.inserted) added++; else updated++; }
    }
    await this.db.update(htImportBatches).set({ rows: data.length, added, updated, rejected }).where(eq(htImportBatches.id, batch.id));
    await this.svc.log(ctx, 'import', null, { batchId: batch.id, rows: data.length, added, updated, rejected });
    return { batchId: batch.id, rows: data.length, added, updated, rejected };
  }

  @Get('admin/ht/log')
  async accessLog(@Ctx() ctx: RequestContext, @Query('userId') userId?: string) {
    this.staff(ctx);
    const rows = await this.db.select({ l: htAccessLog, name: users.fullName }).from(htAccessLog).innerJoin(users, eq(users.id, htAccessLog.userId))
      .where(userId ? eq(htAccessLog.userId, userId) : undefined).orderBy(desc(htAccessLog.createdAt)).limit(500);
    return rows.map(({ l, name }) => ({ ...l, name }));
  }

  /** Deletes every HT consumer record, visit and proposal (the access log is kept). */
  @Post('admin/ht/purge')
  @HttpCode(200)
  async purge(@Ctx() ctx: RequestContext, @Req() req: Request, @Body(body(z.object({ confirm: z.literal('DELETE ALL HT DATA') }))) _b: { confirm: string }) {
    this.staff(ctx);
    await this.svc.gate(ctx, req);
    const [{ n }] = await this.db.select({ n: count() }).from(htConsumers);
    await this.db.transaction(async (tx) => { await tx.delete(htProposals); await tx.delete(htVisits); await tx.delete(htConsumers); await tx.delete(htImportBatches); });
    await this.svc.log(ctx, 'purge', null, { consumers: Number(n) });
    return { deleted: Number(n) };
  }
}

@Module({ imports: [SolarModule], controllers: [HtLeadsController], providers: [HtService] })
export class HtLeadsModule {}
