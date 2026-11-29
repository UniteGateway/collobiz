/**
 * Public opportunity feed (tested in test/web-feed.e2e.ts). Once a day the app reads the approved official sources —
 * CPPP (Central Public Procurement Portal), SECI tenders and PM Surya Ghar — and adds what it finds to a review queue.
 *
 *  - Only enabled sources are read; enabling one records who approved it. robots.txt is honoured; each request
 *    identifies COLLABIZ; one page per source per day.
 *  - Nothing reaches members until a Unite administrator approves it (or the source is set to auto-publish).
 *  - Members always see the source, the date it was found and a link to the official page. Items past their closing
 *    date expire automatically. These are public notices, not COLLABIZ offers.
 */
import { BadRequestException, Body, Controller, ForbiddenException, Get, HttpCode, Injectable, Logger, Module, NotFoundException, Param, ParseUUIDPipe, Patch, Post, Query, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { and, desc, eq, gte, ilike, inArray, isNull, lt, or, sql } from 'drizzle-orm';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { z } from 'zod';
import { InjectDb, type Db } from '../../db/client';
import { config } from '../../config';
import { memberships, notifications, webItems, webRuns, webSources } from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';
import { classify, hash, parseCppp, parsePmSuryaGhar, parseSeci, robotsAllows, type FeedItem } from './parsers';

const staff = (ctx: RequestContext) => ctx.platformRoles.some((r) => r === 'super_admin' || r === 'unite_admin');
const today = () => new Date().toISOString().slice(0, 10);
const UA = 'COLLABIZ-OpportunityFeed/1.0 (+public tender and scheme notices; one request per source per day)';
export const SOURCES = [
  { code: 'seci', name: 'SECI tenders', kind: 'tenders', url: 'https://www.seci.co.in/tenders', homepage: 'https://www.seci.co.in' },
  { code: 'cppp', name: 'CPPP — Central Public Procurement Portal', kind: 'tenders', url: 'https://eprocure.gov.in/cppp/latestactivetendersnew/cpppdata', homepage: 'https://eprocure.gov.in/cppp/' },
  { code: 'pm_surya_ghar', name: 'PM Surya Ghar: Muft Bijli Yojana', kind: 'scheme', url: 'https://pmsuryaghar.gov.in/', homepage: 'https://pmsuryaghar.gov.in/' },
] as const;
const SEEDED_APPROVAL = 'Requested by the COLLABIZ owner on 29 Nov 2026 (start with CPPP, SECI and PM Surya Ghar). Check each site’s terms of use before production.';

@Injectable()
export class WebFeedService implements OnModuleInit, OnModuleDestroy {
  constructor(@InjectDb() private db: Db, private audit: AuditService) {}
  private readonly log = new Logger('WebFeed');
  private timer?: NodeJS.Timeout;
  private seeded?: Promise<void>;
  onModuleInit() {
    if (config().NODE_ENV === 'test') return;
    // Checks hourly; each source runs once a day after 06:30 IST.
    this.timer = setInterval(() => void this.daily().catch((e) => this.log.error(`daily feed failed: ${e}`)), 3600_000);
    this.timer.unref();
  }
  onModuleDestroy() { if (this.timer) clearInterval(this.timer); }

  ensure() {
    this.seeded ??= (async () => {
      await this.db.insert(webSources).values(SOURCES.map((s) => ({ ...s, enabled: true, approvalNote: SEEDED_APPROVAL, approvedAt: new Date() }))).onConflictDoNothing();
    })().catch((e) => { this.seeded = undefined; throw e; });
    return this.seeded;
  }

  async daily(now = new Date()) {
    await this.ensure();
    const ist = new Date(now.getTime() + 5.5 * 3600_000);
    if (ist.getUTCHours() * 60 + ist.getUTCMinutes() < 6 * 60 + 30) return [];
    const day = ist.toISOString().slice(0, 10);
    const due = (await this.db.select().from(webSources).where(eq(webSources.enabled, true)))
      .filter((s) => !s.lastRunAt || new Date(s.lastRunAt.getTime() + 5.5 * 3600_000).toISOString().slice(0, 10) !== day);
    const out = [];
    for (const s of due) out.push(await this.run(s.code, 'schedule'));
    return out;
  }

  private async fetchText(url: string, code: string): Promise<string> {
    const dir = config().WEB_FEED_FIXTURE_DIR;
    if (dir) return readFile(join(dir, `${code}.html`), 'utf8'); // tests and offline demos read saved pages
    let res: Response;
    try { res = await fetch(url, { headers: { 'user-agent': UA, accept: 'text/html,application/xhtml+xml' }, redirect: 'follow', signal: AbortSignal.timeout(30_000) }); }
    catch (e) { const c = (e as { cause?: { code?: string } }).cause?.code; throw new Error(`Could not connect to the site${c ? ` (${c})` : ''}. Some government portals accept only visitors from India — run the server in an Indian region.`); }
    if (!res.ok) throw new Error(`The site answered ${res.status}${res.status === 403 ? ' (refused — some government portals accept only visitors from India)' : ''}`);
    const buf = Buffer.from(await res.arrayBuffer());
    if (buf.length > 5_000_000) throw new Error('Page larger than 5 MB');
    return buf.toString('utf8');
  }
  private async allowed(url: string, code: string) {
    if (config().WEB_FEED_FIXTURE_DIR) return true;
    const u = new URL(url);
    try {
      const r = await fetch(`${u.origin}/robots.txt`, { headers: { 'user-agent': UA }, signal: AbortSignal.timeout(15_000) });
      if (!r.ok) return true; // no robots.txt: no restriction stated
      return robotsAllows(await r.text(), u.pathname, 'collabiz');
    } catch { this.log.warn(`robots.txt unavailable for ${code}`); return true; }
  }

  /** Reads one source and updates the queue. Errors are recorded on the source and the run; nothing is invented. */
  async run(code: string, trigger: 'schedule' | 'manual') {
    await this.ensure();
    const [src] = await this.db.select().from(webSources).where(eq(webSources.code, code));
    if (!src) throw new NotFoundException('Source not found');
    if (!src.enabled) throw new BadRequestException('This source is switched off');
    const [run] = await this.db.insert(webRuns).values({ sourceCode: code, trigger, status: 'running' }).returning();
    const finish = async (v: { status: string; found?: number; added?: number; updated?: number; expired?: number; error?: string | null; contentHash?: string | null }) => {
      await this.db.update(webRuns).set({ status: v.status, found: v.found ?? 0, added: v.added ?? 0, updated: v.updated ?? 0, expired: v.expired ?? 0, error: v.error ?? null, finishedAt: new Date() }).where(eq(webRuns.id, run.id));
      await this.db.update(webSources).set({ lastRunAt: new Date(), lastStatus: v.status, lastError: v.error ?? null, lastFound: v.found ?? 0, ...(v.contentHash ? { contentHash: v.contentHash } : {}), updatedAt: new Date() }).where(eq(webSources.code, code));
      return { source: code, ...v };
    };
    try {
      if (!(await this.allowed(src.url, code))) return finish({ status: 'blocked_by_robots', error: 'The site’s robots.txt does not allow reading this page' });
      const html = await this.fetchText(src.url, code);
      let items: FeedItem[]; let contentHash: string | null = null;
      if (code === 'seci') items = parseSeci(html, src.url);
      else if (code === 'cppp') items = parseCppp(html, src.url);
      else if (code === 'pm_surya_ghar') { const r = parsePmSuryaGhar(html, src.url, src.contentHash); items = r.items; contentHash = r.contentHash; }
      else throw new Error('No reader for this source');
      let added = 0, updated = 0;
      for (const it of items) {
        const c = classify(it);
        const h = hash(JSON.stringify([it.title, it.summary, it.refNo, it.closesOn, it.url]));
        const v = { kind: it.kind, title: it.title.slice(0, 500), summary: it.summary?.slice(0, 2000) ?? null, organisation: it.organisation, refNo: it.refNo, url: it.url, publishedOn: it.publishedOn, closesOn: it.closesOn,
          sector: c.sector, goals: c.goals, businessTypes: c.businessTypes, state: c.state, contentHash: h, lastSeenAt: new Date(), updatedAt: new Date() };
        const [cur] = await this.db.select({ id: webItems.id, h: webItems.contentHash }).from(webItems).where(and(eq(webItems.sourceCode, code), eq(webItems.externalId, it.externalId)));
        if (!cur) { await this.db.insert(webItems).values({ sourceCode: code, externalId: it.externalId, status: src.autoPublish ? 'approved' : 'pending', ...v }); added++; }
        else { await this.db.update(webItems).set(cur.h === h ? { lastSeenAt: new Date() } : v).where(eq(webItems.id, cur.id)); if (cur.h !== h) updated++; }
      }
      const exp = await this.db.update(webItems).set({ status: 'expired', updatedAt: new Date() })
        .where(and(eq(webItems.sourceCode, code), inArray(webItems.status, ['pending', 'approved']), lt(webItems.closesOn, today()))).returning({ id: webItems.id });
      if (added && !src.autoPublish) await this.notifyStaff(`${added} new item${added === 1 ? '' : 's'} from ${src.name} to review`, 'Approve what members should see in Opportunity feed.');
      return finish({ status: 'ok', found: items.length, added, updated, expired: exp.length, contentHash });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      this.log.warn(`${code}: ${msg}`);
      return finish({ status: 'failed', error: msg.slice(0, 500) });
    }
  }
  private async notifyStaff(title: string, text: string) {
    const admins = await this.db.selectDistinct({ u: memberships.userId }).from(memberships).where(and(inArray(memberships.role, ['unite_admin', 'super_admin']), eq(memberships.status, 'active')));
    if (admins.length) await this.db.insert(notifications).values(admins.map((a) => ({ userId: a.u, kind: 'announcement', title, body: text, link: '/web-feed' })));
  }

  /** Approved, open items for members, optionally filtered by sector / goals / business types / text. */
  async published(f: { sector?: string; goals?: string[]; types?: string[]; q?: string; kind?: string; limit?: number }) {
    await this.ensure();
    const rows = await this.db.select({ i: webItems, source: webSources.name }).from(webItems).innerJoin(webSources, eq(webSources.code, webItems.sourceCode))
      .where(and(eq(webItems.status, 'approved'), or(isNull(webItems.closesOn), gte(webItems.closesOn, today())),
        f.kind ? eq(webItems.kind, f.kind) : undefined, f.sector ? eq(webItems.sector, f.sector) : undefined,
        f.q ? or(ilike(webItems.title, `%${f.q}%`), ilike(webItems.organisation, `%${f.q}%`)) : undefined,
        f.goals?.length ? sql`${webItems.goals} && ${sql.raw(`ARRAY[${f.goals.map((g) => `'${g.replace(/[^a-z_]/g, '')}'`).join(',')}]::text[]`)}` : undefined,
        f.types?.length ? sql`${webItems.businessTypes} && ${sql.raw(`ARRAY[${f.types.map((g) => `'${g.replace(/[^a-z_]/g, '')}'`).join(',')}]::text[]`)}` : undefined))
      .orderBy(sql`${webItems.closesOn} asc nulls last`).limit(Math.min(f.limit ?? 20, 100));
    return rows.map((r) => view(r.i, r.source));
  }
}
const view = (i: typeof webItems.$inferSelect, source: string) => ({
  id: i.id, kind: i.kind, title: i.title, summary: i.summary, organisation: i.organisation, refNo: i.refNo, url: i.url, publishedOn: i.publishedOn, closesOn: i.closesOn,
  sector: i.sector, state: i.state, goals: i.goals, businessTypes: i.businessTypes, source, sourceCode: i.sourceCode, foundOn: i.firstSeenAt.toISOString().slice(0, 10), status: i.status,
  note: 'Public notice from an official source — read the full document and apply on the official portal. Not a COLLABIZ offer.',
});

const SourceEdit = z.object({ enabled: z.boolean().optional(), autoPublish: z.boolean().optional(), approvalNote: z.string().trim().min(10).max(1000).optional() });
const Review = z.object({ ids: z.array(z.string().uuid()).min(1).max(200), decision: z.enum(['approve', 'reject']), note: z.string().trim().max(500).optional() });

@ApiTags('web-feed')
@Controller()
export class WebFeedController {
  constructor(@InjectDb() private db: Db, private feed: WebFeedService, private audit: AuditService) {}
  private mustStaff(ctx: RequestContext) { if (!staff(ctx)) throw new ForbiddenException('Unite administrators only'); }

  @Get('public-notices')
  list(@Query() q: Record<string, string>) {
    return this.feed.published({ sector: q.sector, kind: q.kind, q: q.q?.slice(0, 80), goals: q.goals?.split(',').filter(Boolean), types: q.types?.split(',').filter(Boolean), limit: Number(q.limit) || 20 });
  }

  @Get('admin/web-feed')
  async overview(@Ctx() ctx: RequestContext) {
    this.mustStaff(ctx); await this.feed.ensure();
    const sources = await this.db.select().from(webSources).orderBy(webSources.code);
    const counts = await this.db.select({ s: webItems.sourceCode, st: webItems.status, n: sql<number>`count(*)::int` }).from(webItems).groupBy(webItems.sourceCode, webItems.status);
    const runs = await this.db.select().from(webRuns).orderBy(desc(webRuns.startedAt)).limit(20);
    return { sources: sources.map((s) => ({ ...s, counts: Object.fromEntries(counts.filter((c) => c.s === s.code).map((c) => [c.st, Number(c.n)])) })), runs };
  }
  @Patch('admin/web-feed/sources/:code')
  async edit(@Ctx() ctx: RequestContext, @Param('code') code: string, @Body(body(SourceEdit)) b: z.infer<typeof SourceEdit>) {
    this.mustStaff(ctx); await this.feed.ensure();
    const [s] = await this.db.select().from(webSources).where(eq(webSources.code, code));
    if (!s) throw new NotFoundException('Source not found');
    if (b.enabled && !s.enabled && !b.approvalNote) throw new BadRequestException('Record who approved reading this source and that its terms allow it');
    const [u] = await this.db.update(webSources).set({ ...b, ...(b.enabled && !s.enabled ? { approvedBy: ctx.userId, approvedAt: new Date() } : {}), updatedAt: new Date() }).where(eq(webSources.code, code)).returning();
    await this.audit.record(ctx, { action: 'web_feed.source_updated', objectType: 'web_source', objectId: code, before: { enabled: s.enabled, autoPublish: s.autoPublish }, after: b });
    return u;
  }
  @Post('admin/web-feed/sources/:code/run')
  @HttpCode(200)
  async runNow(@Ctx() ctx: RequestContext, @Param('code') code: string) {
    this.mustStaff(ctx);
    const r = await this.feed.run(code, 'manual');
    await this.audit.record(ctx, { action: 'web_feed.run', objectType: 'web_source', objectId: code, after: r });
    return r;
  }
  @Get('admin/web-feed/items')
  async items(@Ctx() ctx: RequestContext, @Query('status') status = 'pending', @Query('source') source?: string) {
    this.mustStaff(ctx);
    const rows = await this.db.select({ i: webItems, source: webSources.name }).from(webItems).innerJoin(webSources, eq(webSources.code, webItems.sourceCode))
      .where(and(eq(webItems.status, status), source ? eq(webItems.sourceCode, source) : undefined)).orderBy(sql`${webItems.closesOn} asc nulls last`).limit(300);
    return rows.map((r) => view(r.i, r.source));
  }
  @Post('admin/web-feed/items/review')
  @HttpCode(200)
  async review(@Ctx() ctx: RequestContext, @Body(body(Review)) b: z.infer<typeof Review>) {
    this.mustStaff(ctx);
    const to = b.decision === 'approve' ? 'approved' : 'rejected';
    const done = await this.db.update(webItems).set({ status: to, reviewNote: b.note ?? null, reviewedBy: ctx.userId, reviewedAt: new Date(), updatedAt: new Date() })
      .where(and(inArray(webItems.id, b.ids), inArray(webItems.status, ['pending', 'approved', 'rejected']))).returning({ id: webItems.id });
    await this.audit.record(ctx, { action: `web_feed.${to}`, objectType: 'web_item', objectId: b.ids[0], after: { count: done.length, ids: b.ids.slice(0, 50) } });
    return { updated: done.length, status: to };
  }
  @Get('public-notices/:id')
  async one(@Param('id', ParseUUIDPipe) id: string) {
    const [r] = await this.db.select({ i: webItems, source: webSources.name }).from(webItems).innerJoin(webSources, eq(webSources.code, webItems.sourceCode)).where(and(eq(webItems.id, id), eq(webItems.status, 'approved')));
    if (!r) throw new NotFoundException('Not found');
    return view(r.i, r.source);
  }
}

@Module({ controllers: [WebFeedController], providers: [WebFeedService], exports: [WebFeedService] })
export class WebFeedModule {}
