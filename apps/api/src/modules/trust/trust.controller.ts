/**
 * Trust Score (tested in test/trust.e2e.ts). One explainable 0–100 score per business from records on COLLABIZ
 * (rules in packages/types/src/trust-score.ts). Recomputed on request at most every hour; one snapshot per day keeps the
 * history. Full breakdown and tips for the business itself; the score, band and component points for others.
 */
import { BadRequestException, Controller, Get, Injectable, Module, NotFoundException, Param, ParseUUIDPipe, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { and, desc, eq, inArray, sql, type SQL } from 'drizzle-orm';
import { TRUST_BAND_LABELS, computeTrust, type TrustBand, type TrustInput, type TrustResult } from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import { organizations, partnerProfiles, trustScores } from '../../db/schema';
import { Ctx, RequireOrg, type RequestContext } from '../../common/context';

type Row = Record<string, unknown>;
const n = (v: unknown) => Number(v ?? 0);

@Injectable()
export class TrustService {
  constructor(@InjectDb() private db: Db) {}
  private async one(q: SQL): Promise<Row> { const r = await this.db.execute(q); return ((r as unknown as { rows?: Row[] }).rows ?? (r as unknown as Row[]))[0] ?? {}; }

  /** Gathers the inputs from the same confirmed records the Proof passport uses. */
  async input(orgId: string): Promise<TrustInput | null> {
    const [org] = await this.db.select({ kyb: organizations.verificationStatus, since: organizations.createdAt }).from(organizations).where(eq(organizations.id, orgId));
    if (!org) return null;
    const [pp] = await this.db.select().from(partnerProfiles).where(eq(partnerProfiles.organizationId, orgId));
    const o = sql`${orgId}::uuid`;
    const d = await this.one(sql`select
      (select count(*) from milestones m join projects p on p.id = m.project_id where m.certified_at is not null and coalesce(m.assigned_org_id, p.lead_org_id) = ${o}) as ms,
      (select count(*) from milestones m join projects p on p.id = m.project_id where m.certified_at is not null and m.submitted_at is not null and coalesce(m.assigned_org_id, p.lead_org_id) = ${o}) as ms_known,
      (select count(*) from milestones m join projects p on p.id = m.project_id where m.certified_at is not null and m.submitted_at is not null and m.submitted_at::date <= m.due_date and coalesce(m.assigned_org_id, p.lead_org_id) = ${o}) as ms_on_time,
      (select count(*) from xchange_legs where from_org_id = ${o} and status = 'accepted') as xd,
      (select count(*) from micro_contracts where worker_org_id = ${o} and status in ('accepted', 'paid')) as micro,
      (select count(*) from projects where lead_org_id = ${o} and status in ('completed', 'closed')) as projects`);
    const p = await this.one(sql`select
      (select count(*) from project_invoices i join projects p on p.id = i.project_id where p.owner_org_id = ${o} and i.status = 'paid') as inv,
      (select count(*) from project_invoices i join projects p on p.id = i.project_id where p.owner_org_id = ${o} and i.status = 'paid' and i.due_date is not null) as inv_known,
      (select count(*) from project_invoices i join projects p on p.id = i.project_id where p.owner_org_id = ${o} and i.status = 'paid' and i.due_date is not null and i.paid_at::date <= i.due_date) as inv_on_time,
      (select count(*) from micro_contracts where org_id = ${o} and status = 'paid') as micro_paid,
      (select count(*) from micro_contracts where org_id = ${o} and status = 'paid' and history @> '[{"status":"payment_confirmed"}]'::jsonb) as micro_confirmed`);
    const a = await this.one(sql`select
      (select count(*) from contracts where executed_at is not null and (issuer_org_id = ${o} or counterparty_org_id = ${o})) as contracts,
      (select count(*) from commitments c join commitment_parties p on p.commitment_id = c.id where p.org_id = ${o} and c.bound_at is not null) as commits`);
    const rv = await this.one(sql`select count(*) as c, avg((quality + timeliness + communication) / 3.0) as avg from partner_reviews where subject_org_id = ${o} and status = 'published'`);
    const ce = await this.one(sql`select count(*) as c, avg(stars) as avg from ce_ratings where to_org_id = ${o}`);
    const ds = await this.one(sql`select
      count(*) filter (where status in ('open', 'appealed')) as open, count(*) filter (where decision = 'upheld') as upheld,
      count(*) filter (where decision = 'partly_upheld') as partly, count(*) filter (where decision in ('not_upheld', 'settled')) as not_upheld
      from resolution_cases where against_org_id = ${o}`);
    const rc = n(rv.c), cc = n(ce.c);
    const reviewAvg = rc + cc ? (n(rv.avg) * rc + n(ce.avg) * cc) / (rc + cc) : null;
    const profile = pp ? [!!pp.headline, (pp.sectors ?? []).length > 0, (pp.regions ?? []).length > 0, !!pp.about].filter(Boolean).length / 4 : 0;
    return {
      kyb: org.kyb === 'verified', gstin: !!pp?.gstin, profileComplete: profile, ageDays: Math.floor((Date.now() - org.since.getTime()) / 86400000),
      delivery: { records: n(d.ms) + n(d.xd) + n(d.micro) + n(d.projects), onTimeKnown: n(d.ms_known), onTime: n(d.ms_on_time) },
      payment: { invoices: n(p.inv), onTimeKnown: n(p.inv_known), onTime: n(p.inv_on_time), microPaid: n(p.micro_paid), microConfirmed: n(p.micro_confirmed) },
      agreements: n(a.contracts) + n(a.commits),
      reviews: { count: rc + cc, avg: reviewAvg },
      disputes: { open: n(ds.open), upheld: n(ds.upheld), partly: n(ds.partly), notUpheld: n(ds.not_upheld) },
    };
  }

  /** Computes and stores today's snapshot. */
  async compute(orgId: string): Promise<TrustResult | null> {
    const x = await this.input(orgId);
    if (!x) return null;
    const t = computeTrust(x);
    const day = new Date().toISOString().slice(0, 10);
    const v = { score: t.score, band: t.band, confidence: t.confidence, components: t.components.map((c) => ({ key: c.key, points: c.points, max: c.max })), computedAt: new Date() };
    await this.db.insert(trustScores).values({ orgId, day, ...v }).onConflictDoUpdate({ target: [trustScores.orgId, trustScores.day], set: v });
    return t;
  }

  /** Score badges for many businesses: today's snapshot if under an hour old, otherwise recomputed. */
  async badges(orgIds: string[]) {
    const ids = [...new Set(orgIds)].slice(0, 50);
    if (!ids.length) return new Map<string, { score: number; band: TrustBand; bandLabel: string; confidence: string }>();
    const day = new Date().toISOString().slice(0, 10);
    const snaps = await this.db.select().from(trustScores).where(and(inArray(trustScores.orgId, ids), eq(trustScores.day, day)));
    const fresh = new Map(snaps.filter((s) => Date.now() - s.computedAt.getTime() < 3600_000).map((s) => [s.orgId, s]));
    const out = new Map<string, { score: number; band: TrustBand; bandLabel: string; confidence: string }>();
    for (const id of ids) {
      const s = fresh.get(id);
      if (s) out.set(id, { score: s.score, band: s.band as TrustBand, bandLabel: TRUST_BAND_LABELS[s.band as TrustBand], confidence: s.confidence });
      else { const t = await this.compute(id); if (t) out.set(id, { score: t.score, band: t.band, bandLabel: t.bandLabel, confidence: t.confidence }); }
    }
    return out;
  }
}

@ApiTags('trust')
@Controller('trust')
export class TrustController {
  constructor(@InjectDb() private db: Db, private trust: TrustService) {}

  /** The business's own score: full breakdown, tips and history. */
  @Get('me')
  @RequireOrg()
  async mine(@Ctx() ctx: RequestContext) {
    const t = await this.trust.compute(ctx.orgId!);
    if (!t) throw new NotFoundException('Business not found');
    const history = await this.db.select({ day: trustScores.day, score: trustScores.score }).from(trustScores).where(eq(trustScores.orgId, ctx.orgId!)).orderBy(desc(trustScores.day)).limit(12);
    return { ...t, history: history.reverse() };
  }

  /** Another business's score: points per component, no evidence detail. Only verified, non-platform businesses. */
  @Get('orgs/:id')
  async org(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const [o] = await this.db.select({ name: organizations.displayName, kyb: organizations.verificationStatus, type: organizations.type }).from(organizations).where(eq(organizations.id, id));
    const own = ctx.memberships.some((m) => m.organizationId === id);
    if (!o || o.type === 'platform' || (o.kyb !== 'verified' && !own)) throw new NotFoundException('Business not found');
    const t = await this.trust.compute(id);
    return { orgId: id, name: o.name, score: t!.score, band: t!.band, bandLabel: t!.bandLabel, confidence: t!.confidence, components: t!.components.map(({ key, label, points, max }) => ({ key, label, points, max })), note: t!.note };
  }

  @Get('badges')
  async badges(@Query('ids') ids?: string) {
    const list = (ids ?? '').split(',').map((s) => s.trim()).filter(Boolean);
    if (list.some((x) => !/^[0-9a-f-]{36}$/i.test(x))) throw new BadRequestException('ids must be organisation ids');
    const verified = list.length ? (await this.db.select({ id: organizations.id }).from(organizations).where(and(inArray(organizations.id, list.slice(0, 50)), eq(organizations.verificationStatus, 'verified')))).map((r) => r.id) : [];
    const m = await this.trust.badges(verified);
    return [...m.entries()].map(([orgId, b]) => ({ orgId, ...b }));
  }
}

@Module({ controllers: [TrustController], providers: [TrustService], exports: [TrustService] })
export class TrustModule {}
