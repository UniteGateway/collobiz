/**
 * COLLAB + BUSINESS OFFERS — the core journey (tested in test/collab.e2e.ts):
 *
 *   What I have → What I need → Matching → Application → Commercial proposal → Agreement → Execution → Earnings
 *
 *  - Assets and needs are an organisation's own; resources marked "verified partners" are visible to verified partners
 *    for reverse matching. Verification of a resource covers that resource only.
 *  - A business offer is ONE opportunity record (route `partner_listing`) plus its offer details. Partners draft; only
 *    verified organisations submit; COLLABIZ moderators approve with the checks they actually did. Regulated categories
 *    (business sale, acquisition, urgent exit, investment) are discovery only and never transacted here.
 *  - Applications reuse the opportunity application flow. Once the owner shortlists or accepts, either party may send a
 *    proposal; rounds alternate; the receiving party accepts. Acceptance by both parties is recorded as the approval of
 *    the agreement, which is generated in Contracts (issuer = the paying party) and then signed there. Projects,
 *    milestones, invoices and payments use the existing Projects flow.
 *  - Earnings for a collaboration separate pipeline value, contract value, invoiced and collected — never mixed.
 */
import { BadRequestException, Body, ConflictException, Controller, Delete, ForbiddenException, Get, HttpCode, Logger, Module, NotFoundException, Param, ParseUUIDPipe, Patch, Post, Query, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { and, desc, eq, inArray, isNull, lt, ne, or, sql } from 'drizzle-orm';
import { z } from 'zod';
import {
  ASSET_LABELS, BusinessOfferSchema, SECTOR_CODES, CollabAssetSchema, CollabNeedSchema, CollabProposalSchema, NEED_LABELS, OFFER_CATEGORY_CODES, OFFER_OPEN, OFFER_STATUS_LABELS, PRICING_LABELS,
  CollabInvitationSchema, EXPIRY_REMINDER_DAYS, INVITATION_STATUS_LABELS, INVITES_PER_DAY, UNITE_FIRST_HOURS, UniteDecisionSchema, dueExpiryReminder, inUniteWindow, invitationStatus,
  canOfferMove, isRegulatedCategory, nextProposalTurn, offerCategoryLabel, reverseMatches, scoreOffer, scoreProgram, sectorName,
  type AssetKind, type MatchAsset, type MatchNeed, type NeedKind, type OfferCategory, type OfferStatus,
} from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import { config } from '../../config';
import {
  businessOffers, collabAssets, collabInvitations, dealSources, groupCompanies, offerInterests, users, collabNeeds, collabProposals, contractVersions, contracts, memberships, notifications, opportunities, opportunityApplications, opportunityEvents, organizations,
  partnerCapacity, projectInvoices, projects, uniteVentures,
} from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, Public, RequireOrg, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';
import { Idempotent } from '../../common/idempotency';
import { randomDigits, sha256 } from '../../common/crypto';
import { viewerOf } from '../../common/viewer';
import { OpportunitiesModule } from '../opportunities/opportunities.controller';
import { OpportunitiesService } from '../opportunities/opportunities.service';
import { draftsFrom, readPage, tidy } from './deal-agent';

type Offer = typeof businessOffers.$inferSelect;
type Opp = typeof opportunities.$inferSelect;
type Proposal = typeof collabProposals.$inferSelect;
type ProposalTerms = z.infer<typeof CollabProposalSchema>;
const today = () => new Date().toISOString().slice(0, 10);
const inr = (paise?: number | null) => (paise == null ? 'to be agreed' : `INR ${(paise / 100).toLocaleString('en-IN', { minimumFractionDigits: 2 })}`);
const MODERATION_CHECKS = ['publisher_kyb_verified', 'authority_to_offer_confirmed', 'documents_reviewed', 'duplicate_check_done', 'category_permitted', 'source_checked'] as const;
export const CHECK_LABELS: Record<string, string> = {
  publisher_kyb_verified: 'Publisher’s business verification (KYB) is complete', authority_to_offer_confirmed: 'Publisher confirmed authority to make this offer',
  documents_reviewed: 'Supporting documents were reviewed', duplicate_check_done: 'Checked for duplicate listings', category_permitted: 'Category is permitted on COLLABIZ',
  source_checked: 'Source page opened and the deal confirmed there',
};
/** Who put a deal on the list, as viewers see it. */
export const SOURCE_LABELS: Record<string, string> = { member: 'Posted by a member', unite: 'Added by the Unite team', agent: 'Found by the AI agent · checked by the Unite team' };
const UniteDealSchema = z.object({
  ownerOrgId: z.string().uuid(), title: z.string().trim().min(8).max(160), summary: z.string().trim().min(20).max(4000), category: z.enum(OFFER_CATEGORY_CODES as unknown as [string, ...string[]]),
  side: z.enum(['offering', 'seeking']).default('offering'), sector: z.enum(SECTOR_CODES), city: z.string().trim().max(80).optional(), region: z.string().trim().max(80).optional(),
  expiresOn: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), upfrontRequired: z.boolean().default(false), eligibility: z.string().trim().max(2000).optional(),
});
const InterestSchema = z.object({ bring: z.string().trim().min(10, 'Say in a sentence what you bring').max(1000), message: z.string().trim().max(2000).optional() });
const DealSourceSchema = z.object({ name: z.string().trim().min(3).max(120), url: z.string().trim().url().max(500), kind: z.enum(['government_notice', 'company_page']), ownerOrgId: z.string().uuid(),
  approvalNote: z.string().trim().min(10, 'Say why this source may be read (for example, its terms allow it)').max(1000) });
const ModerateSchema = z.object({ decision: z.enum(['approve', 'reject', 'suspend', 'reinstate']), checks: z.array(z.enum(MODERATION_CHECKS)).default([]), note: z.string().trim().max(2000).optional() })
  .refine((x) => x.decision !== 'approve' || x.checks.includes('publisher_kyb_verified') || x.checks.includes('source_checked'), { message: 'Approval needs at least the publisher’s KYB check (or, for a deal the agent found, the source check)', path: ['checks'] })
  .refine((x) => x.decision === 'approve' || x.decision === 'reinstate' || (x.note?.length ?? 0) >= 5, { message: 'Give the reason', path: ['note'] });

@ApiTags('collab')
@Controller()
export class CollabController implements OnModuleInit, OnModuleDestroy {
  constructor(@InjectDb() private db: Db, private audit: AuditService, private opps: OpportunitiesService) {}
  private readonly log = new Logger('Collab');
  private timer?: NodeJS.Timeout;
  /** Hourly: expire offers, end lapsed Unite first-look windows and send expiry reminders (also runnable via POST /admin/business-offers/sweep). */
  onModuleInit() {
    if (config().NODE_ENV === 'test') return;
    this.timer = setInterval(() => void this.sweepAll().catch((e) => this.log.error(`collab sweep failed: ${e}`)), 3600_000);
    this.timer.unref();
  }
  onModuleDestroy() { if (this.timer) clearInterval(this.timer); }

  // ------------------------------------------------------------------ helpers
  private org(ctx: RequestContext) {
    if (!ctx.orgId) throw new ForbiddenException('Choose or create your business account first');
    return ctx.orgId;
  }
  private manager(ctx: RequestContext, orgId: string) {
    return ctx.memberships.some((m) => m.organizationId === orgId && (m.role === 'org_owner' || m.role === 'org_admin'));
  }
  private moderator(ctx: RequestContext) {
    return viewerOf(ctx).platform && (ctx.caps.has('opportunity.moderate') || ctx.platformRoles.includes('super_admin'));
  }
  private async notifyOrg(orgId: string, title: string, text: string, link: string) {
    const ms = await this.db.select({ u: memberships.userId }).from(memberships).where(and(eq(memberships.organizationId, orgId), eq(memberships.status, 'active')));
    if (ms.length) await this.db.insert(notifications).values(ms.map((m) => ({ userId: m.u, kind: 'announcement', title, body: text, link })));
  }
  /** Offers past their expiry stop being listed. Run before every read; cheap and idempotent. */
  private async sweepExpired() {
    const gone = await this.db.update(businessOffers).set({ status: 'expired', updatedAt: new Date() }).where(and(inArray(businessOffers.status, ['active', 'negotiating', 'verified', 'under_review']), lt(businessOffers.expiresOn, today()))).returning({ id: businessOffers.opportunityId });
    if (!gone.length) return 0;
    const os = await this.db.update(opportunities).set({ listed: false, updatedAt: new Date() }).where(inArray(opportunities.id, gone.map((g) => g.id))).returning({ id: opportunities.id, code: opportunities.code, title: opportunities.title, owner: opportunities.ownerOrgId });
    for (const o of os) await this.notifyOrg(o.owner, `Your offer ${o.code} has expired`, `“${o.title}” is no longer listed. Renew it to list it again.`, `/business-offers/${o.id}`);
    return os.length;
  }
  /** Ends Unite first-look windows that have lapsed: the offer is listed for everyone and the publisher is told. */
  private async releaseLapsed() {
    const due = await this.db.select({ id: businessOffers.opportunityId }).from(businessOffers)
      .where(and(inArray(businessOffers.status, OFFER_OPEN), isNull(businessOffers.uniteReleasedAt), lt(businessOffers.uniteReviewUntil, new Date())));
    for (const d of due) await this.releaseToAll(d.id, 'The Unite company’s first-look window ended');
    return due.length;
  }
  private async releaseToAll(id: string, why: string) {
    const [b] = await this.db.update(businessOffers).set({ uniteReleasedAt: new Date(), updatedAt: new Date() }).where(and(eq(businessOffers.opportunityId, id), isNull(businessOffers.uniteReleasedAt))).returning();
    if (!b) return;
    const [o] = await this.db.update(opportunities).set({ listed: OFFER_OPEN.includes(b.status as OfferStatus), updatedAt: new Date() }).where(eq(opportunities.id, id)).returning();
    await this.notifyOrg(o.ownerOrgId, `Your offer ${o.code} is now listed for all verified partners`, `${why}. Partners can now find and apply to “${o.title}”.`, `/business-offers/${id}`);
  }
  /** 7-day and 1-day expiry reminders to the publisher, each sent once. */
  private async remindExpiring() {
    const horizon = new Date(Date.now() + Math.max(...EXPIRY_REMINDER_DAYS) * 86400000).toISOString().slice(0, 10);
    const rows = await this.db.select({ b: businessOffers, o: opportunities }).from(businessOffers).innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId))
      .where(and(inArray(businessOffers.status, OFFER_OPEN), sql`${businessOffers.expiresOn} <= ${horizon}`, sql`${businessOffers.expiresOn} >= ${today()}`));
    let sent = 0;
    for (const r of rows) {
      const due = dueExpiryReminder({ expiresOn: r.b.expiresOn, reminded7At: r.b.reminded7At, reminded1At: r.b.reminded1At }, today());
      if (!due) continue;
      const [won] = await this.db.update(businessOffers).set(due === 1 ? { reminded1At: new Date(), reminded7At: r.b.reminded7At ?? new Date() } : { reminded7At: new Date() })
        .where(and(eq(businessOffers.opportunityId, r.o.id), due === 1 ? isNull(businessOffers.reminded1At) : isNull(businessOffers.reminded7At))).returning({ id: businessOffers.opportunityId });
      if (!won) continue; // another sweep sent it
      const when = due === 1 ? (r.b.expiresOn === today() ? 'today' : 'tomorrow') : `on ${new Date(r.b.expiresOn).toLocaleDateString('en-IN', { day: 'numeric', month: 'long' })}`;
      await this.notifyOrg(r.o.ownerOrgId, `Offer ${r.o.code} expires ${when}`, `“${r.o.title}” stops being listed after ${r.b.expiresOn}. Close it if it is done, or renew it once it expires.`, `/business-offers/${r.o.id}`);
      sent++;
    }
    return sent;
  }
  async sweepAll() {
    const expired = await this.sweepExpired();
    const released = await this.releaseLapsed();
    const reminders = await this.remindExpiring();
    return { expired, released, reminders };
  }
  /** The Unite company that gets first look: an active group company covering the sector, never the publisher itself. */
  private async uniteReviewerFor(o: Opp) {
    const [gc] = await this.db.select({ id: groupCompanies.organizationId }).from(groupCompanies).innerJoin(organizations, eq(organizations.id, groupCompanies.organizationId))
      .where(and(sql`${o.sector} = any(${groupCompanies.sectors})`, eq(groupCompanies.status, 'active'), eq(groupCompanies.receivesLeads, true), ne(groupCompanies.organizationId, o.ownerOrgId)))
      .orderBy(organizations.createdAt).limit(1);
    return gc?.id ?? null;
  }
  private isReviewer(ctx: RequestContext | null, b: Offer) {
    return !!ctx?.orgId && !!b.uniteReviewOrgId && ctx.orgId === b.uniteReviewOrgId;
  }
  private async setOfferStatus(ctx: RequestContext, o: Offer, to: OfferStatus, extra: Partial<Offer> = {}, tx: Db = this.db) {
    if (!canOfferMove(o.status, to)) throw new ConflictException(`An offer cannot move from ${OFFER_STATUS_LABELS[o.status as OfferStatus]} to ${OFFER_STATUS_LABELS[to]}`);
    const [u] = await tx.update(businessOffers).set({ ...extra, status: to, updatedAt: new Date() }).where(and(eq(businessOffers.opportunityId, o.opportunityId), eq(businessOffers.status, o.status))).returning();
    if (!u) throw new ConflictException('This offer was changed by someone else. Reload and try again.');
    const listed = OFFER_OPEN.includes(to) && !inUniteWindow(u);
    await tx.update(opportunities).set({ listed, ...(listed ? { publishedAt: sql`coalesce(${opportunities.publishedAt}, now())` } : {}), updatedAt: new Date() } as never).where(eq(opportunities.id, o.opportunityId));
    await this.audit.record(ctx, { action: `business_offer.${to}`, objectType: 'opportunity', objectId: o.opportunityId, before: { status: o.status }, after: { status: to } }, tx);
    return u;
  }
  private async loadOffer(id: string) {
    const [r] = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName, ownerCity: organizations.city }).from(businessOffers)
      .innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId)).where(eq(businessOffers.opportunityId, id)).limit(1);
    if (!r) throw new NotFoundException('Offer not found');
    return r;
  }
  private present(r: { b: Offer; o: Opp; owner: string }, ctx: RequestContext | null) {
    const own = !!ctx && ctx.memberships.some((m) => m.organizationId === r.o.ownerOrgId);
    return {
      id: r.o.id, code: r.o.code, title: r.o.title, summary: r.o.summary, sector: r.o.sector, sectorName: sectorName(r.o.sector), city: r.o.city, region: r.o.region, country: r.o.country,
      estimatedValue: r.o.estimatedValue, category: r.b.category, categoryLabel: offerCategoryLabel(r.b.category), side: r.b.side, status: r.b.status, statusLabel: OFFER_STATUS_LABELS[r.b.status as OfferStatus],
      expiresOn: r.b.expiresOn, upfrontRequired: r.b.upfrontRequired, upfrontAmount: r.b.upfrontAmount, eligibility: r.b.eligibility, territory: r.b.territory, regulated: isRegulatedCategory(r.b.category),
      checks: r.b.checks.map((c) => CHECK_LABELS[c] ?? c), publisher: own || !r.o.buyerConfidential ? r.owner : 'Confidential — revealed after the publisher accepts your application',
      confidential: r.o.buyerConfidential, isOwner: own, publishedAt: r.o.publishedAt, moderationNote: own ? r.b.moderationNote : null, renewals: r.b.renewals,
      uniteFirst: own || this.isReviewer(ctx, r.b) || (!!ctx && this.moderator(ctx)) ? (r.b.uniteReviewUntil ? { until: r.b.uniteReviewUntil, open: inUniteWindow(r.b), releasedAt: r.b.uniteReleasedAt, decision: r.b.uniteDecision, note: r.b.uniteDecisionNote, decidedAt: r.b.uniteDecidedAt } : { consent: r.b.uniteFirstConsent, open: false }) : null,
      uniteReview: this.isReviewer(ctx, r.b) && inUniteWindow(r.b),
      source: r.b.source, sourceLabel: SOURCE_LABELS[r.b.source] ?? SOURCE_LABELS.member, sourceUrl: r.b.sourceUrl, sourceName: r.b.sourceName,
    };
  }
  private async myProfile(orgId: string) {
    const [assets, needs] = await Promise.all([
      this.db.select().from(collabAssets).where(and(eq(collabAssets.orgId, orgId), isNull(collabAssets.archivedAt))).orderBy(desc(collabAssets.createdAt)),
      this.db.select().from(collabNeeds).where(and(eq(collabNeeds.orgId, orgId), isNull(collabNeeds.archivedAt))).orderBy(desc(collabNeeds.createdAt)),
    ]);
    return { assets, needs };
  }
  private asMatchAsset(a: typeof collabAssets.$inferSelect): MatchAsset & { visibility: string } {
    return { id: a.id, orgId: a.orgId, kind: a.kind as AssetKind, region: a.region, city: a.city, country: a.country, sectors: a.sectors, models: a.models, capacity: a.capacity, available: a.available, visibility: a.visibility };
  }
  private asMatchNeed(n: typeof collabNeeds.$inferSelect): MatchNeed {
    return { id: n.id, orgId: n.orgId, kind: n.kind as NeedKind, sectors: n.sectors, regions: n.regions, zeroUpfrontOnly: n.zeroUpfrontOnly };
  }

  // ------------------------------------------------------------------ 1–2. what I have / what I need
  @Get('collab/profile')
  @RequireOrg()
  async profile(@Ctx() ctx: RequestContext) {
    const orgId = this.org(ctx);
    const p = await this.myProfile(orgId);
    const [cap] = await this.db.select().from(partnerCapacity).where(eq(partnerCapacity.organizationId, orgId)).limit(1);
    return { ...p, capacity: cap ?? null, verified: ctx.orgVerificationStatus === 'verified', canEdit: this.manager(ctx, orgId) };
  }

  @Post('collab/assets')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async addAsset(@Ctx() ctx: RequestContext, @Body(body(CollabAssetSchema)) b: z.infer<typeof CollabAssetSchema>) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException('Only the owner or an admin of your business can declare its resources');
    const n = await this.db.$count(collabAssets, and(eq(collabAssets.orgId, orgId), isNull(collabAssets.archivedAt)));
    if (n >= 50) throw new ConflictException('You can list up to 50 resources. Archive one you no longer offer.');
    const [a] = await this.db.insert(collabAssets).values({ ...b, orgId, createdBy: ctx.userId }).returning();
    await this.audit.record(ctx, { action: 'collab.asset_added', objectType: 'collab_asset', objectId: a.id, after: { kind: b.kind, title: b.title } });
    return a;
  }

  @Patch('collab/assets/:id')
  @RequireOrg()
  async updateAsset(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(CollabAssetSchema)) b: z.infer<typeof CollabAssetSchema>) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException('Only the owner or an admin of your business can edit its resources');
    const [a] = await this.db.select().from(collabAssets).where(and(eq(collabAssets.id, id), eq(collabAssets.orgId, orgId), isNull(collabAssets.archivedAt))).limit(1);
    if (!a) throw new NotFoundException('Resource not found');
    // A material change to a verified resource needs fresh verification.
    const material = a.kind !== b.kind || a.capacity !== (b.capacity ?? null) || a.title !== b.title;
    const [u] = await this.db.update(collabAssets).set({ ...b, ...(material && a.verification === 'verified' ? { verification: 'self_declared', verifiedAt: null, verifiedBy: null } : {}), updatedAt: new Date() }).where(eq(collabAssets.id, id)).returning();
    await this.audit.record(ctx, { action: 'collab.asset_updated', objectType: 'collab_asset', objectId: id, before: { kind: a.kind, capacity: a.capacity, verification: a.verification }, after: { kind: u.kind, capacity: u.capacity, verification: u.verification } });
    return u;
  }

  @Delete('collab/assets/:id')
  @RequireOrg()
  @HttpCode(200)
  async archiveAsset(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException();
    const [u] = await this.db.update(collabAssets).set({ archivedAt: new Date(), available: false }).where(and(eq(collabAssets.id, id), eq(collabAssets.orgId, orgId), isNull(collabAssets.archivedAt))).returning({ id: collabAssets.id });
    if (!u) throw new NotFoundException('Resource not found');
    await this.audit.record(ctx, { action: 'collab.asset_archived', objectType: 'collab_asset', objectId: id });
    return { ok: true };
  }

  @Post('collab/needs')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async addNeed(@Ctx() ctx: RequestContext, @Body(body(CollabNeedSchema)) b: z.infer<typeof CollabNeedSchema>) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException('Only the owner or an admin of your business can add what it needs');
    const n = await this.db.$count(collabNeeds, and(eq(collabNeeds.orgId, orgId), isNull(collabNeeds.archivedAt)));
    if (n >= 30) throw new ConflictException('You can list up to 30 needs. Archive one that is met.');
    const [r] = await this.db.insert(collabNeeds).values({ ...b, orgId, createdBy: ctx.userId }).returning();
    await this.audit.record(ctx, { action: 'collab.need_added', objectType: 'collab_need', objectId: r.id, after: { kind: b.kind } });
    return r;
  }

  @Delete('collab/needs/:id')
  @RequireOrg()
  @HttpCode(200)
  async archiveNeed(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException();
    const [u] = await this.db.update(collabNeeds).set({ archivedAt: new Date() }).where(and(eq(collabNeeds.id, id), eq(collabNeeds.orgId, orgId), isNull(collabNeeds.archivedAt))).returning({ id: collabNeeds.id });
    if (!u) throw new NotFoundException('Need not found');
    return { ok: true };
  }

  // ------------------------------------------------------------------ 3. matching
  /** Offers, Unite programmes and (for verified partners) other partners' resources, each with the reasons it matched. */
  @Get('collab/matches')
  @RequireOrg()
  async matches(@Ctx() ctx: RequestContext) {
    await this.sweepExpired();
    const orgId = this.org(ctx);
    const { assets, needs } = await this.myProfile(orgId);
    const A = assets.map((a) => this.asMatchAsset(a)), N = needs.map((n) => this.asMatchNeed(n));
    if (!A.length && !N.length) return { offers: [], programs: [], partners: [], empty: true, note: 'Tell us what you have and what you need to see matches.' };
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName }).from(businessOffers)
      .innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(and(inArray(businessOffers.status, OFFER_OPEN), ne(opportunities.ownerOrgId, orgId))).limit(500);
    const t = today();
    const offers = rows.map((r) => ({ r, m: scoreOffer({ id: r.o.id, orgId: r.o.ownerOrgId, category: r.b.category as OfferCategory, side: r.b.side as 'offering' | 'seeking', sector: r.o.sector, region: r.o.region, city: r.o.city, country: r.o.country, upfrontRequired: r.b.upfrontRequired, status: r.b.status, expiresOn: r.b.expiresOn }, A, N, t) }))
      .filter((x) => x.m).sort((a, b) => b.m!.score - a.m!.score).slice(0, 30).map((x) => ({ offer: this.present(x.r, ctx), score: x.m!.score, reasons: x.m!.reasons }));
    const vs = await this.db.select().from(uniteVentures).limit(200);
    const programs = vs.map((v) => ({ v, m: scoreProgram({ id: v.id, name: v.name, sector: v.sector, roles: v.roles, open: v.open && (!v.regulatedReason || !!v.clearedAt) }, A, N) }))
      .filter((x) => x.m).sort((a, b) => b.m!.score - a.m!.score).slice(0, 12)
      .map((x) => ({ program: { id: x.v.id, slug: x.v.slug, name: x.v.name, tagline: x.v.tagline, sector: x.v.sector, sectorName: sectorName(x.v.sector) }, score: x.m!.score, reasons: x.m!.reasons }));
    // Reverse matching: only verified partners see other partners' published resources, and never private ones.
    let partners: unknown[] = [];
    if (viewerOf(ctx).verified && N.length) {
      const others = await this.db.select({ a: collabAssets, org: organizations.displayName, city: organizations.city }).from(collabAssets).innerJoin(organizations, eq(organizations.id, collabAssets.orgId))
        .where(and(isNull(collabAssets.archivedAt), eq(collabAssets.visibility, 'verified_partners'), eq(collabAssets.available, true), ne(collabAssets.orgId, orgId), eq(organizations.verificationStatus, 'verified'))).limit(1000);
      const found = reverseMatches(N.map((n) => ({ kind: n.kind, sectors: n.sectors, regions: n.regions, orgId })), others.map((o) => this.asMatchAsset(o.a)));
      partners = found.map((f) => { const o = others.find((x) => x.a.id === f.item.id)!; return { resource: { id: o.a.id, kind: o.a.kind, kindLabel: ASSET_LABELS[o.a.kind as AssetKind], title: o.a.title, description: o.a.description, city: o.a.city, region: o.a.region, capacity: o.a.capacity, verification: o.a.verification }, organization: o.org, score: f.score, reasons: f.reasons, forNeed: NEED_LABELS[f.via as NeedKind] ?? f.via }; });
    }
    return { offers, programs, partners, empty: false, note: 'Matches are suggestions from the rules shown with each one. They are not offers of work or guarantees of income.' };
  }

  // ------------------------------------------------------------------ 4. business offers
  /** Offers inside a Unite first-look window are visible only to that Unite company (and the publisher, via “mine”). */
  private visibleNow(ctx: RequestContext) {
    return or(isNull(businessOffers.uniteReviewUntil), sql`${businessOffers.uniteReleasedAt} is not null`, lt(businessOffers.uniteReviewUntil, new Date()), ctx.orgId ? eq(businessOffers.uniteReviewOrgId, ctx.orgId) : undefined);
  }

  @Get('business-offers')
  async listOffers(@Ctx() ctx: RequestContext, @Query('category') category?: string, @Query('q') q?: string, @Query('region') region?: string, @Query('side') side?: string, @Query('zeroUpfront') zero?: string, @Query('sector') sector?: string) {
    await this.sweepExpired();
    if (category && !(OFFER_CATEGORY_CODES as readonly string[]).includes(category)) throw new BadRequestException('Unknown category');
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName }).from(businessOffers)
      .innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(and(inArray(businessOffers.status, OFFER_OPEN), this.visibleNow(ctx), category ? eq(businessOffers.category, category) : undefined, side ? eq(businessOffers.side, side) : undefined,
        region ? eq(opportunities.region, region) : undefined, sector ? eq(opportunities.sector, sector) : undefined, zero === '1' ? eq(businessOffers.upfrontRequired, false) : undefined,
        q ? or(sql`${opportunities.title} ilike ${'%' + q + '%'}`, sql`${opportunities.summary} ilike ${'%' + q + '%'}`, eq(opportunities.code, q.toUpperCase())) : undefined))
      .orderBy(desc(opportunities.publishedAt)).limit(200);
    const counts = await this.db.select({ c: businessOffers.category, n: sql<number>`count(*)::int` }).from(businessOffers).where(and(inArray(businessOffers.status, OFFER_OPEN), this.visibleNow(ctx))).groupBy(businessOffers.category);
    return { items: rows.map((r) => this.present(r, ctx)), counts: Object.fromEntries(counts.map((c) => [c.c, Number(c.n)])) };
  }

  @Get('business-offers/mine')
  @RequireOrg()
  async mine(@Ctx() ctx: RequestContext) {
    await this.sweepExpired();
    const orgId = this.org(ctx);
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName, applicants: sql<number>`(select count(*)::int from opportunity_applications x where x.opportunity_id = ${opportunities.id} and x.status <> 'withdrawn')` })
      .from(businessOffers).innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(eq(opportunities.ownerOrgId, orgId)).orderBy(desc(businessOffers.updatedAt));
    return rows.map((r) => ({ ...this.present(r, ctx), applicants: Number(r.applicants) }));
  }

  @Post('business-offers')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async createOffer(@Ctx() ctx: RequestContext, @Body(body(BusinessOfferSchema.and(z.object({ submit: z.boolean().default(false) })))) b: z.infer<typeof BusinessOfferSchema> & { submit: boolean }) {
    const orgId = this.org(ctx);
    if (!this.manager(ctx, orgId)) throw new ForbiddenException('Only the owner or an admin of your business can publish offers');
    if (b.submit && ctx.orgVerificationStatus !== 'verified') throw new ForbiddenException('Complete your business verification (KYB) before publishing offers. You can save a draft meanwhile.');
    if (b.expiresOn <= today()) throw new BadRequestException('Choose an expiry date in the future');
    if (b.expiresOn > new Date(Date.now() + 366 * 86400000).toISOString().slice(0, 10)) throw new BadRequestException('Offers can run for up to a year; renew them after that');
    if (b.assetIds.length) {
      const own = await this.db.select({ id: collabAssets.id }).from(collabAssets).where(and(inArray(collabAssets.id, b.assetIds), eq(collabAssets.orgId, orgId)));
      if (own.length !== new Set(b.assetIds).size) throw new BadRequestException('Link only your own resources');
    }
    // Duplicate detection: same publisher, category and title already open or pending.
    const dup = await this.db.select({ id: opportunities.id }).from(businessOffers).innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId))
      .where(and(eq(opportunities.ownerOrgId, orgId), eq(businessOffers.category, b.category), sql`lower(${opportunities.title}) = lower(${b.title})`, inArray(businessOffers.status, ['draft', 'pending_verification', 'verified', 'under_review', 'active', 'negotiating']))).limit(1);
    if (dup.length) throw new ConflictException('You already have this offer. Edit or renew it instead of creating another.');
    const code = await this.opps.nextCode();
    const id = await this.db.transaction(async (tx) => {
      const [o] = await tx.insert(opportunities).values({
        code, title: b.title, summary: b.summary, sector: b.sector, kind: b.side === 'offering' ? 'service' : 'project', route: 'partner_listing', source: 'partner_listing', city: b.city, region: b.region, country: b.country,
        estimatedValue: b.estimatedValue, visibility: 'verified_partners', minLevel: 'verified', ownerOrgId: orgId, status: 'draft', listed: false, buyerConfidential: b.confidential, createdBy: ctx.userId,
      }).returning();
      await tx.insert(opportunityEvents).values({ opportunityId: o.id, version: 1, fromStatus: null, toStatus: 'draft', reason: 'Business offer drafted', actorUserId: ctx.userId });
      await tx.insert(businessOffers).values({ opportunityId: o.id, category: b.category, side: b.side, expiresOn: b.expiresOn, upfrontRequired: b.upfrontRequired, upfrontAmount: b.upfrontAmount ?? null, eligibility: b.eligibility, territory: b.territory, assetIds: b.assetIds, uniteFirstConsent: b.uniteFirstConsent });
      await this.audit.record(ctx, { action: 'business_offer.created', objectType: 'opportunity', objectId: o.id, after: { code, category: b.category } }, tx as unknown as Db);
      return o.id;
    });
    if (b.submit) await this.submitOffer(ctx, id);
    return this.offerDetail(ctx, id);
  }

  /** Submit for verification. Only verified businesses can publish; a regulated category is accepted for discovery only. */
  @Post('business-offers/:id/submit')
  @RequireOrg()
  @HttpCode(200)
  async submitOffer(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const r = await this.loadOffer(id);
    if (!this.manager(ctx, r.o.ownerOrgId)) throw new ForbiddenException('Only the owner or an admin of the publishing business can submit');
    if (ctx.orgId !== r.o.ownerOrgId || ctx.orgVerificationStatus !== 'verified') throw new ForbiddenException('Complete your business verification (KYB) before publishing offers');
    await this.setOfferStatus(ctx, r.b, 'pending_verification');
    return this.offerDetail(ctx, id);
  }

  @Post('business-offers/:id/renew')
  @RequireOrg()
  @HttpCode(200)
  async renew(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ expiresOn: z.string().regex(/^\d{4}-\d{2}-\d{2}$/) }))) b: { expiresOn: string }) {
    const r = await this.loadOffer(id);
    if (!this.manager(ctx, r.o.ownerOrgId)) throw new ForbiddenException();
    if (r.b.status !== 'expired') throw new ConflictException('Only expired offers are renewed');
    if (b.expiresOn <= today()) throw new BadRequestException('Choose an expiry date in the future');
    await this.setOfferStatus(ctx, r.b, 'pending_verification', { expiresOn: b.expiresOn, renewals: r.b.renewals + 1, checks: [] });
    return this.offerDetail(ctx, id);
  }

  @Post('business-offers/:id/close')
  @RequireOrg()
  @HttpCode(200)
  async closeOffer(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ reason: z.string().trim().min(5).max(1000) }))) b: { reason: string }) {
    const r = await this.loadOffer(id);
    if (!this.manager(ctx, r.o.ownerOrgId)) throw new ForbiddenException();
    await this.db.transaction(async (tx) => {
      await this.setOfferStatus(ctx, r.b, 'closed', {}, tx as unknown as Db);
      if (['qualification', 'proposal', 'negotiation'].includes(r.o.status)) await this.opps.transition(ctx, id, 'lost', `Offer closed by the publisher: ${b.reason}`, tx as unknown as Db, undefined, { listed: false });
    });
    return this.offerDetail(ctx, id);
  }

  /** Detail. Non-owners see only open offers; the owner also sees applications and suggested partners. */
  @Get('business-offers/:id')
  async offerDetail(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    await this.sweepExpired();
    const r = await this.loadOffer(id);
    const own = ctx.memberships.some((m) => m.organizationId === r.o.ownerOrgId);
    const party = ctx.orgId ? (await this.db.select({ id: opportunityApplications.id }).from(opportunityApplications).where(and(eq(opportunityApplications.opportunityId, id), eq(opportunityApplications.organizationId, ctx.orgId))).limit(1))[0] : undefined;
    if (!own && !this.moderator(ctx) && !OFFER_OPEN.includes(r.b.status as OfferStatus) && !party) throw new NotFoundException('Offer not found');
    if (!own && !this.moderator(ctx) && !party && inUniteWindow(r.b) && !this.isReviewer(ctx, r.b)) throw new NotFoundException('Offer not found');
    const view = this.present(r, ctx);
    const assets = r.b.assetIds.length ? await this.db.select().from(collabAssets).where(and(inArray(collabAssets.id, r.b.assetIds), isNull(collabAssets.archivedAt))) : [];
    const applyCheck = ctx.orgId && !own ? await this.opps.eligibility(ctx, r.o) : null;
    const myApplication = ctx.orgId && !own ? (await this.db.select().from(opportunityApplications).where(and(eq(opportunityApplications.opportunityId, id), eq(opportunityApplications.organizationId, ctx.orgId), ne(opportunityApplications.status, 'withdrawn'))).limit(1))[0] ?? null : null;
    let applications: unknown[] = [], suggested: unknown[] = [], invitations: unknown[] = [];
    const myInvitation = ctx.orgId && !own ? (await this.db.select().from(collabInvitations).where(and(eq(collabInvitations.opportunityId, id), eq(collabInvitations.toOrgId, ctx.orgId))).limit(1))[0] ?? null : null;
    if (own) {
      applications = await this.opps.applicants(ctx, r.o);
      invitations = await this.invitationRows(eq(collabInvitations.opportunityId, id), 'sent');
      if (viewerOf(ctx).verified && OFFER_OPEN.includes(r.b.status as OfferStatus)) {
        const others = await this.db.select({ a: collabAssets, org: organizations.displayName }).from(collabAssets).innerJoin(organizations, eq(organizations.id, collabAssets.orgId))
          .where(and(isNull(collabAssets.archivedAt), eq(collabAssets.visibility, 'verified_partners'), ne(collabAssets.orgId, r.o.ownerOrgId), eq(organizations.verificationStatus, 'verified'))).limit(1000);
        suggested = reverseMatches([{ category: r.b.category as OfferCategory, side: r.b.side as 'offering' | 'seeking', sectors: [r.o.sector], regions: r.o.region ? [r.o.region] : [], orgId: r.o.ownerOrgId }], others.map((o) => this.asMatchAsset(o.a)), 8)
          .map((f) => { const o = others.find((x) => x.a.id === f.item.id)!; return { orgId: o.a.orgId, organization: o.org, resource: { kind: o.a.kind, kindLabel: ASSET_LABELS[o.a.kind as AssetKind], title: o.a.title, city: o.a.city, capacity: o.a.capacity, verification: o.a.verification }, score: f.score, reasons: f.reasons }; });
      }
    }
    const answersInterest = own || (r.b.source !== 'member' && this.moderator(ctx));
    const interests = answersInterest ? await this.interestsFor(id) : [];
    const myInterest = ctx.orgId && !own ? await this.myInterest(id, ctx.orgId, r.owner) : null;
    return { ...view, interests, canAnswerInterest: answersInterest && (this.manager(ctx, r.o.ownerOrgId) || (r.b.source !== 'member' && this.moderator(ctx))), myInterest, invitations, invitation: myInvitation ? { id: myInvitation.id, message: myInvitation.message, status: invitationStatus(myInvitation.status, !!myApplication, OFFER_OPEN.includes(r.b.status as OfferStatus)), createdAt: myInvitation.createdAt } : null,
      assets: assets.map((a) => ({ id: a.id, kind: a.kind, kindLabel: ASSET_LABELS[a.kind as AssetKind], title: a.title, capacity: a.capacity, verification: a.verification })), applyCheck, myApplication, applications, suggested,
      notice: view.regulated ? 'Business sales, acquisitions, exits and investments are listed for discovery only. COLLABIZ does not arrange or execute these transactions; they continue through an appropriately licensed channel.' : null };
  }

  // ------------------------------------------------------------------ moderation (COLLABIZ staff)
  @Get('admin/business-offers')
  async queue(@Ctx() ctx: RequestContext, @Query('status') status = 'pending_verification') {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    await this.sweepExpired();
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName, kyb: organizations.verificationStatus }).from(businessOffers)
      .innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(status === 'all' ? undefined : eq(businessOffers.status, status)).orderBy(desc(businessOffers.updatedAt)).limit(300);
    return rows.map((r) => ({ ...this.present(r, ctx), publisher: r.owner, publisherKyb: r.kyb }));
  }

  @Post('admin/business-offers/:id/moderate')
  @HttpCode(200)
  async moderate(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(ModerateSchema)) b: z.infer<typeof ModerateSchema>) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const r = await this.loadOffer(id);
    if (ctx.memberships.some((m) => m.organizationId === r.o.ownerOrgId)) throw new ForbiddenException('You cannot moderate your own organisation’s offer');
    if (b.decision === 'approve' && r.b.source === 'agent' && !b.checks.includes('source_checked')) throw new BadRequestException('Open the source page and confirm the deal there before approving a deal the agent found');
    if (b.decision === 'approve' && r.b.source !== 'agent' && !b.checks.includes('publisher_kyb_verified')) throw new BadRequestException('Approval needs at least the publisher’s KYB check');
    const stamp = { moderatedBy: ctx.userId, moderatedAt: new Date(), moderationNote: b.note ?? null };
    let firstLook: string | null = null;
    await this.db.transaction(async (tx) => {
      const t = tx as unknown as Db;
      if (b.decision === 'approve') {
        const [org] = await t.select({ v: organizations.verificationStatus }).from(organizations).where(eq(organizations.id, r.o.ownerOrgId));
        if (org?.v !== 'verified') throw new ConflictException('The publisher is no longer verified');
        const v = await this.setOfferStatus(ctx, r.b, 'verified', { ...stamp, checks: b.checks }, t);
        await this.setOfferStatus(ctx, v, 'active', {}, t);
        if (r.o.status === 'draft') await this.opps.transition(ctx, id, 'qualification', 'Business offer verified and published', t, undefined, { listed: true, publishedAt: new Date() });
        // Unite first: with the publisher's consent, the matching Unite company gets a first look before everyone else.
        const reviewer = r.b.uniteFirstConsent && !r.b.uniteReviewUntil ? await this.uniteReviewerFor(r.o) : null;
        if (reviewer) {
          await t.update(businessOffers).set({ uniteReviewOrgId: reviewer, uniteReviewUntil: new Date(Date.now() + UNITE_FIRST_HOURS * 3600_000) }).where(eq(businessOffers.opportunityId, id));
          await t.update(opportunities).set({ listed: false }).where(eq(opportunities.id, id));
          await this.audit.record(ctx, { action: 'business_offer.unite_first_started', objectType: 'opportunity', objectId: id, after: { reviewer, hours: UNITE_FIRST_HOURS } }, t);
          firstLook = reviewer;
        }
      } else if (b.decision === 'reject') await this.setOfferStatus(ctx, r.b, 'rejected', stamp, t);
      else if (b.decision === 'suspend') await this.setOfferStatus(ctx, r.b, 'suspended', stamp, t);
      else await this.setOfferStatus(ctx, r.b, 'active', stamp, t);
    });
    if (firstLook) await this.notifyOrg(firstLook, `First look: ${r.o.title}`, `A verified partner offered Unite companies the first look at ${r.o.code} for ${UNITE_FIRST_HOURS} hours before it is listed for everyone. Say whether you are interested or pass.`, `/business-offers/${id}`);
    await this.notifyOrg(r.o.ownerOrgId, `Your offer ${r.o.code}: ${b.decision === 'approve' ? (firstLook ? `approved — Unite first look for ${UNITE_FIRST_HOURS} hours, then listed` : 'published') : b.decision === 'reinstate' ? 'reinstated' : b.decision === 'reject' ? 'not approved' : 'suspended'}`, b.note ?? 'Your business offer has been reviewed.', `/business-offers/${id}`);
    return this.offerDetail(ctx, id);
  }

  /** Runs the offer housekeeping now (for an external scheduler; the API also runs it hourly). */
  @Post('admin/business-offers/sweep')
  @HttpCode(200)
  async sweepNow(@Ctx() ctx: RequestContext) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    return this.sweepAll();
  }

  // ------------------------------------------------------------------ business deals on the home page
  /** Live deals for everyone, signed in or not: the count, counts by type, and the newest few. Unite first-look deals stay hidden. */
  @Public()
  @Get('public/business-deals')
  async publicDeals(@Query('limit') limitQ?: string) {
    await this.sweepExpired();
    const limit = Math.min(Math.max(Number(limitQ) || 6, 1), 24);
    const live = and(inArray(businessOffers.status, OFFER_OPEN), or(isNull(businessOffers.uniteReviewUntil), sql`${businessOffers.uniteReleasedAt} is not null`, lt(businessOffers.uniteReviewUntil, new Date())));
    const counts = await this.db.select({ c: businessOffers.category, n: sql<number>`count(*)::int` }).from(businessOffers).where(live).groupBy(businessOffers.category);
    const rows = await this.db.select({ b: businessOffers, o: opportunities, owner: organizations.displayName }).from(businessOffers)
      .innerJoin(opportunities, eq(opportunities.id, businessOffers.opportunityId)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(live).orderBy(desc(opportunities.publishedAt)).limit(limit);
    const byType = counts.map((c) => ({ category: c.c, label: offerCategoryLabel(c.c), count: Number(c.n) })).sort((a, b) => b.count - a.count);
    return {
      total: byType.reduce((t, c) => t + c.count, 0), byType,
      items: rows.map((r) => ({
        id: r.o.id, code: r.o.code, title: r.o.title, summary: r.o.summary.length > 220 ? `${r.o.summary.slice(0, 217)}…` : r.o.summary, category: r.b.category, categoryLabel: offerCategoryLabel(r.b.category),
        side: r.b.side, city: r.o.city, region: r.o.region, source: r.b.source, sourceLabel: SOURCE_LABELS[r.b.source] ?? SOURCE_LABELS.member, sourceUrl: r.b.source === 'agent' ? r.b.sourceUrl : null,
        publisher: r.b.source === 'unite' ? r.owner : null, publishedAt: r.o.publishedAt,
      })),
    };
  }

  /** "Connect": an expression of interest. Any signed-in business may send one per deal; the deal owner is told. */
  @Post('business-offers/:id/interest')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async expressInterest(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(InterestSchema)) b: z.infer<typeof InterestSchema>) {
    const orgId = this.org(ctx);
    const r = await this.loadOffer(id);
    if (r.o.ownerOrgId === orgId) throw new BadRequestException('This is your own deal');
    if (!OFFER_OPEN.includes(r.b.status as OfferStatus) || (inUniteWindow(r.b) && !this.isReviewer(ctx, r.b))) throw new NotFoundException('Offer not found');
    const [had] = await this.db.select().from(offerInterests).where(and(eq(offerInterests.opportunityId, id), eq(offerInterests.orgId, orgId))).limit(1);
    if (had && had.status !== 'withdrawn') throw new ConflictException(`Your business already sent interest in this deal (${had.reference})`);
    const reference = `EOI-${new Date().getFullYear()}-${randomDigits(6)}`;
    const [row] = had
      ? await this.db.update(offerInterests).set({ reference, userId: ctx.userId, bring: b.bring, message: b.message ?? null, status: 'sent', decidedBy: null, decidedAt: null, createdAt: new Date() }).where(eq(offerInterests.id, had.id)).returning()
      : await this.db.insert(offerInterests).values({ reference, opportunityId: id, orgId, userId: ctx.userId, bring: b.bring, message: b.message ?? null }).returning();
    await this.audit.record(ctx, { action: 'business_offer.interest_sent', objectType: 'opportunity', objectId: id, after: { reference } });
    const [org] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, orgId));
    const who = r.b.source === 'agent' ? 'The Unite team will contact the deal owner and reply to you.' : 'The deal owner will reply.';
    await this.notifyOrg(r.o.ownerOrgId, `New interest in ${r.o.code}: ${org?.n ?? 'a business'}`, `${org?.n ?? 'A business'} is interested in “${r.o.title}”: ${b.bring}${r.b.source === 'agent' ? ' (This deal came from a public page; contact its owner using the source link.)' : ''}`, `/business-offers/${id}`);
    return { id: row.id, reference, status: row.status, note: `Interest sent. ${who} Your contact details are shared only if your interest is accepted.` };
  }

  /** The deal owner accepts (contact details are shared both ways) or declines. */
  @Post('business-offers/:id/interests/:interestId/:decision')
  @RequireOrg()
  @HttpCode(200)
  async decideInterest(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Param('interestId', ParseUUIDPipe) interestId: string, @Param('decision') decision: string) {
    if (decision !== 'accept' && decision !== 'decline') throw new BadRequestException('Accept or decline');
    const r = await this.loadOffer(id);
    // Deals the Unite team entered or the agent found are answered by the Unite team as well as the owning company's admins.
    if (!this.manager(ctx, r.o.ownerOrgId) && !(r.b.source !== 'member' && this.moderator(ctx))) throw new ForbiddenException('Only the owner or an admin of the business that posted this deal can answer');
    const [x] = await this.db.update(offerInterests).set({ status: decision === 'accept' ? 'accepted' : 'declined', decidedBy: ctx.userId, decidedAt: new Date() })
      .where(and(eq(offerInterests.id, interestId), eq(offerInterests.opportunityId, id), eq(offerInterests.status, 'sent'))).returning();
    if (!x) throw new ConflictException('This interest was already answered');
    await this.audit.record(ctx, { action: `business_offer.interest_${x.status}`, objectType: 'opportunity', objectId: id, after: { reference: x.reference } });
    await this.notifyOrg(x.orgId, decision === 'accept' ? `${r.owner} accepted your interest (${x.reference})` : `Your interest ${x.reference} was not taken forward`,
      decision === 'accept' ? `Open the deal to see their contact details and talk: “${r.o.title}”.` : `${r.owner} decided not to take your interest in “${r.o.title}” forward. Other deals are open.`, `/business-offers/${id}`);
    return { id: x.id, status: x.status };
  }

  /** Interests in a deal, for its owner (contact details only once accepted). */
  private async interestsFor(id: string) {
    const rows = await this.db.select({ i: offerInterests, org: organizations.displayName, city: organizations.city, kyb: organizations.verificationStatus, name: users.fullName, email: users.email, phone: users.phone })
      .from(offerInterests).innerJoin(organizations, eq(organizations.id, offerInterests.orgId)).innerJoin(users, eq(users.id, offerInterests.userId))
      .where(and(eq(offerInterests.opportunityId, id), ne(offerInterests.status, 'withdrawn'))).orderBy(desc(offerInterests.createdAt));
    return rows.map((x) => ({ id: x.i.id, reference: x.i.reference, organization: x.org, city: x.city, verified: x.kyb === 'verified', bring: x.i.bring, message: x.i.message, status: x.i.status, createdAt: x.i.createdAt,
      contact: x.i.status === 'accepted' ? { name: x.name, email: x.email, phone: x.phone } : null }));
  }
  private async myInterest(id: string, orgId: string, ownerName: string) {
    const [x] = await this.db.select({ i: offerInterests, by: users.fullName, email: users.email, phone: users.phone }).from(offerInterests).leftJoin(users, eq(users.id, offerInterests.decidedBy))
      .where(and(eq(offerInterests.opportunityId, id), eq(offerInterests.orgId, orgId), ne(offerInterests.status, 'withdrawn'))).limit(1);
    return x ? { id: x.i.id, reference: x.i.reference, status: x.i.status, bring: x.i.bring, createdAt: x.i.createdAt,
      contact: x.i.status === 'accepted' ? { organization: ownerName, name: x.by, email: x.email, phone: x.phone } : null } : null;
  }

  /** Creates the opportunity and offer rows for a deal the Unite team entered or the agent drafted. */
  private async insertDeal(ctx: RequestContext, ownerOrgId: string, d: { title: string; summary: string; category: string; side: string; sector: string; city?: string | null; region?: string | null; expiresOn: string; upfrontRequired: boolean; eligibility?: string | null },
    source: 'unite' | 'agent', src: { url?: string; name?: string } = {}) {
    const code = await this.opps.nextCode();
    return this.db.transaction(async (tx) => {
      const [o] = await tx.insert(opportunities).values({
        code, title: d.title, summary: d.summary, sector: d.sector, kind: d.side === 'offering' ? 'service' : 'project', route: 'partner_listing', source: 'partner_listing', city: d.city ?? null, region: d.region ?? null, country: 'IN',
        visibility: 'verified_partners', minLevel: 'verified', ownerOrgId, status: 'draft', listed: false, buyerConfidential: false, createdBy: ctx.userId,
      }).returning();
      await tx.insert(opportunityEvents).values({ opportunityId: o.id, version: 1, fromStatus: null, toStatus: 'draft', reason: source === 'agent' ? 'Deal drafted by the deal agent' : 'Deal entered by the Unite team', actorUserId: ctx.userId });
      const [b] = await tx.insert(businessOffers).values({ opportunityId: o.id, category: d.category, side: d.side, expiresOn: d.expiresOn, upfrontRequired: d.upfrontRequired, eligibility: d.eligibility ?? null, source, sourceUrl: src.url ?? null, sourceName: src.name ?? null }).returning();
      await this.audit.record(ctx, { action: source === 'agent' ? 'business_offer.agent_drafted' : 'business_offer.unite_entered', objectType: 'opportunity', objectId: o.id, after: { code, category: d.category, sourceUrl: src.url ?? null } }, tx as unknown as Db);
      return { o, b };
    });
  }

  /** Manual entry by the Unite team: entered by a person on behalf of a Unite Group company, so it goes live at once. */
  @Post('admin/business-deals')
  @Idempotent()
  @HttpCode(201)
  async addUniteDeal(@Ctx() ctx: RequestContext, @Body(body(UniteDealSchema)) b: z.infer<typeof UniteDealSchema>) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const [g] = await this.db.select({ id: groupCompanies.organizationId }).from(groupCompanies).where(eq(groupCompanies.organizationId, b.ownerOrgId)).limit(1);
    if (!g) throw new BadRequestException('Choose a Unite Group company as the deal owner');
    if (b.expiresOn <= today()) throw new BadRequestException('Choose an expiry date in the future');
    const { o, b: offer } = await this.insertDeal(ctx, b.ownerOrgId, { ...b, upfrontRequired: b.upfrontRequired }, 'unite');
    const p = await this.setOfferStatus(ctx, offer, 'pending_verification');
    const v = await this.setOfferStatus(ctx, p, 'verified', { moderatedBy: ctx.userId, moderatedAt: new Date(), checks: ['category_permitted'], moderationNote: 'Entered by the Unite team' });
    await this.setOfferStatus(ctx, v, 'active');
    await this.opps.transition(ctx, o.id, 'qualification', 'Deal entered by the Unite team and published', this.db, undefined, { listed: true, publishedAt: new Date() });
    return this.offerDetail(ctx, o.id);
  }

  @Get('admin/deal-sources')
  async dealSourceList(@Ctx() ctx: RequestContext) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const rows = await this.db.select({ s: dealSources, owner: organizations.displayName }).from(dealSources).innerJoin(organizations, eq(organizations.id, dealSources.ownerOrgId)).orderBy(desc(dealSources.createdAt));
    const companies = await this.db.select({ id: groupCompanies.organizationId, name: groupCompanies.brandName }).from(groupCompanies).where(eq(groupCompanies.status, 'active')).orderBy(groupCompanies.brandName);
    return { sources: rows.map((r) => ({ ...r.s, owner: r.owner })), companies };
  }

  /** A Unite administrator adds a public page for the agent. It is off until someone enables it. */
  @Post('admin/deal-sources')
  @HttpCode(201)
  async addDealSource(@Ctx() ctx: RequestContext, @Body(body(DealSourceSchema)) b: z.infer<typeof DealSourceSchema>) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const [g] = await this.db.select({ id: groupCompanies.organizationId }).from(groupCompanies).where(eq(groupCompanies.organizationId, b.ownerOrgId)).limit(1);
    if (!g) throw new BadRequestException('Choose a Unite Group company to own the deals');
    const [dup] = await this.db.select({ id: dealSources.id }).from(dealSources).where(eq(dealSources.url, b.url)).limit(1);
    if (dup) throw new ConflictException('This page is already a source');
    const [s] = await this.db.insert(dealSources).values({ ...b, createdBy: ctx.userId }).returning();
    await this.audit.record(ctx, { action: 'deal_source.added', objectType: 'deal_source', objectId: s.id, after: { url: b.url } });
    return s;
  }

  @Patch('admin/deal-sources/:id')
  async toggleDealSource(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ enabled: z.boolean() }))) b: { enabled: boolean }) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const [s] = await this.db.update(dealSources).set({ enabled: b.enabled, ...(b.enabled ? { approvedBy: ctx.userId } : {}) }).where(eq(dealSources.id, id)).returning();
    if (!s) throw new NotFoundException('Source not found');
    await this.audit.record(ctx, { action: b.enabled ? 'deal_source.enabled' : 'deal_source.disabled', objectType: 'deal_source', objectId: id });
    return s;
  }

  /** Runs the agent on one enabled source now: drafts go to the checks queue; pages already drafted are skipped. */
  @Post('admin/deal-sources/:id/run')
  @HttpCode(200)
  async runDealSource(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    if (!this.moderator(ctx)) throw new ForbiddenException('Moderators only');
    const [s] = await this.db.select().from(dealSources).where(eq(dealSources.id, id)).limit(1);
    if (!s) throw new NotFoundException('Source not found');
    if (!s.enabled) throw new ConflictException('Enable this source before running the agent');
    let page: string;
    try { page = await readPage(s.url); } catch (e) {
      const why = e instanceof Error ? e.message : 'The page could not be read';
      await this.db.update(dealSources).set({ lastRunAt: new Date(), lastResult: why }).where(eq(dealSources.id, id));
      throw new BadRequestException(why);
    }
    const found = draftsFrom(page, s.url);
    const known = found.length ? await this.db.select({ u: businessOffers.sourceUrl }).from(businessOffers).where(inArray(businessOffers.sourceUrl, found.map((f) => f.link))) : [];
    const fresh = found.filter((f) => !known.some((k) => k.u === f.link));
    const expires = new Date(Date.now() + 60 * 86400_000).toISOString().slice(0, 10);
    let drafted = 0;
    for (const f of fresh) {
      const d = await tidy(f);
      const { b } = await this.insertDeal(ctx, s.ownerOrgId, { title: d.title, summary: d.summary, category: d.category, side: 'offering', sector: d.sector, city: d.city, region: d.region, expiresOn: expires, upfrontRequired: false }, 'agent', { url: d.link, name: s.name });
      await this.setOfferStatus(ctx, b, 'pending_verification');
      drafted++;
    }
    const result = `${drafted} new draft${drafted === 1 ? '' : 's'} for review · ${found.length - fresh.length} already known · ${found.length} deal${found.length === 1 ? '' : 's'} found on the page`;
    await this.db.update(dealSources).set({ lastRunAt: new Date(), lastResult: result }).where(eq(dealSources.id, id));
    return { drafted, known: found.length - fresh.length, found: found.length, result };
  }

  // ------------------------------------------------------------------ Unite first look
  /** The Unite company says it is interested (the publisher is told and can talk to them) or passes (listed for everyone now). */
  @Post('business-offers/:id/unite-decision')
  @RequireOrg()
  @HttpCode(200)
  async uniteDecision(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(UniteDecisionSchema)) b: z.infer<typeof UniteDecisionSchema>) {
    const r = await this.loadOffer(id);
    if (!this.isReviewer(ctx, r.b) || !ctx.memberships.some((m) => m.organizationId === ctx.orgId && ['org_owner', 'org_admin', 'unite_admin'].includes(m.role))) throw new ForbiddenException('Only the Unite company given the first look can decide');
    if (!inUniteWindow(r.b)) throw new ConflictException('The first-look window has ended');
    await this.db.update(businessOffers).set({ uniteDecision: b.decision === 'pass' ? 'pass' : 'interested', uniteDecisionNote: b.note ?? null, uniteDecidedAt: new Date(), updatedAt: new Date() }).where(eq(businessOffers.opportunityId, id));
    await this.audit.record(ctx, { action: `business_offer.unite_${b.decision}`, objectType: 'opportunity', objectId: id, after: { note: b.note ?? null } });
    const [me] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, ctx.orgId!));
    if (b.decision === 'pass') await this.releaseToAll(id, `${me?.n ?? 'The Unite company'} passed on the first look`);
    else await this.notifyOrg(r.o.ownerOrgId, `${me?.n ?? 'A Unite company'} is interested in ${r.o.code}`, `${b.note}\n\nThey will contact you through COLLABIZ messages. The offer is listed for everyone when the first-look window ends.`, `/business-offers/${id}`);
    return this.offerDetail(ctx, id);
  }

  // ------------------------------------------------------------------ invitations
  private async invitationRows(where: ReturnType<typeof eq>, side: 'sent' | 'received') {
    const rows = await this.db.select({ i: collabInvitations, o: opportunities, b: businessOffers, to: organizations.displayName,
      applied: sql<boolean>`exists(select 1 from opportunity_applications x where x.opportunity_id = ${collabInvitations.opportunityId} and x.organization_id = ${collabInvitations.toOrgId} and x.status <> 'withdrawn')`,
      from: sql<string>`(select display_name from organizations f where f.id = ${collabInvitations.fromOrgId})` })
      .from(collabInvitations).innerJoin(opportunities, eq(opportunities.id, collabInvitations.opportunityId)).innerJoin(businessOffers, eq(businessOffers.opportunityId, collabInvitations.opportunityId))
      .innerJoin(organizations, eq(organizations.id, collabInvitations.toOrgId)).where(where).orderBy(desc(collabInvitations.createdAt)).limit(200);
    return rows.map((r) => {
      const status = invitationStatus(r.i.status, !!r.applied, OFFER_OPEN.includes(r.b.status as OfferStatus));
      return { id: r.i.id, offerId: r.o.id, code: r.o.code, title: r.o.title, expiresOn: r.b.expiresOn, message: r.i.message, status, statusLabel: INVITATION_STATUS_LABELS[status],
        declineReason: r.i.declineReason, createdAt: r.i.createdAt, respondedAt: r.i.respondedAt, ...(side === 'sent' ? { organization: r.to } : { from: r.o.buyerConfidential ? 'A verified business (name shared after it accepts your application)' : r.from }) };
    });
  }

  /** Verified partner businesses the publisher can invite (name search). */
  @Get('collab/partners')
  @RequireOrg()
  async partners(@Ctx() ctx: RequestContext, @Query('q') q = '') {
    if (q.trim().length < 2) return [];
    const rows = await this.db.select({ id: organizations.id, name: organizations.displayName, city: organizations.city }).from(organizations)
      .where(and(eq(organizations.verificationStatus, 'verified'), inArray(organizations.type, ['partner_company', 'partner_individual']), ne(organizations.id, ctx.orgId!), sql`${organizations.displayName} ilike ${'%' + q.trim() + '%'}`))
      .orderBy(organizations.displayName).limit(10);
    return rows;
  }

  /** The publisher invites a verified partner to apply. Open offers only; not during the Unite first look; 25 a day per offer. */
  @Post('business-offers/:id/invitations')
  @RequireOrg()
  @HttpCode(201)
  async invite(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(CollabInvitationSchema)) b: z.infer<typeof CollabInvitationSchema>) {
    const r = await this.loadOffer(id);
    if (ctx.orgId !== r.o.ownerOrgId || !this.manager(ctx, r.o.ownerOrgId)) throw new ForbiddenException('Only the owner or an admin of the publishing business can invite');
    if (!OFFER_OPEN.includes(r.b.status as OfferStatus)) throw new ConflictException('Invite partners once the offer is published');
    if (inUniteWindow(r.b)) throw new ConflictException('The Unite first look is still running. Invite partners once the offer is listed for everyone.');
    if (b.orgId === r.o.ownerOrgId) throw new BadRequestException('You cannot invite your own business');
    const [to] = await this.db.select().from(organizations).where(eq(organizations.id, b.orgId)).limit(1);
    if (!to || to.verificationStatus !== 'verified' || !['partner_company', 'partner_individual'].includes(to.type)) throw new BadRequestException('Only verified partner businesses can be invited');
    const [applied] = await this.db.select({ id: opportunityApplications.id }).from(opportunityApplications).where(and(eq(opportunityApplications.opportunityId, id), eq(opportunityApplications.organizationId, b.orgId), ne(opportunityApplications.status, 'withdrawn'))).limit(1);
    if (applied) throw new ConflictException(`${to.displayName} has already applied`);
    const [{ n }] = await this.db.select({ n: sql<number>`count(*)::int` }).from(collabInvitations).where(and(eq(collabInvitations.opportunityId, id), sql`${collabInvitations.createdAt} > now() - interval '24 hours'`));
    if (Number(n) >= INVITES_PER_DAY) throw new ConflictException(`You can send up to ${INVITES_PER_DAY} invitations a day for one offer`);
    const [inv] = await this.db.insert(collabInvitations).values({ opportunityId: id, fromOrgId: r.o.ownerOrgId, toOrgId: b.orgId, message: b.message, createdBy: ctx.userId }).onConflictDoNothing().returning();
    if (!inv) throw new ConflictException(`${to.displayName} is already invited`);
    await this.audit.record(ctx, { action: 'business_offer.invited', objectType: 'opportunity', objectId: id, after: { to: b.orgId } });
    await this.notifyOrg(b.orgId, `${r.o.buyerConfidential ? 'A verified business' : r.owner} invited you to apply: ${r.o.title}`, b.message, `/business-offers/${id}`);
    return { id: inv.id, organization: to.displayName, status: 'sent', statusLabel: INVITATION_STATUS_LABELS.sent };
  }

  /** Invitations my business received and sent. */
  @Get('collab/invitations')
  @RequireOrg()
  async invitations(@Ctx() ctx: RequestContext) {
    const orgId = this.org(ctx);
    const [received, sent] = await Promise.all([this.invitationRows(eq(collabInvitations.toOrgId, orgId), 'received'), this.invitationRows(eq(collabInvitations.fromOrgId, orgId), 'sent')]);
    return { received, sent };
  }

  @Post('collab/invitations/:id/decline')
  @RequireOrg()
  @HttpCode(200)
  async declineInvitation(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) invId: string, @Body(body(z.object({ reason: z.string().trim().max(500).optional() }))) b: { reason?: string }) {
    const [inv] = await this.db.select().from(collabInvitations).where(eq(collabInvitations.id, invId)).limit(1);
    if (!inv || inv.toOrgId !== ctx.orgId) throw new NotFoundException('Invitation not found');
    if (!this.manager(ctx, inv.toOrgId)) throw new ForbiddenException('Only an owner or admin can decline for your business');
    if (inv.status !== 'sent') throw new ConflictException('Already answered');
    await this.db.update(collabInvitations).set({ status: 'declined', declineReason: b.reason ?? null, respondedBy: ctx.userId, respondedAt: new Date() }).where(eq(collabInvitations.id, invId));
    const [me] = await this.db.select({ n: organizations.displayName }).from(organizations).where(eq(organizations.id, inv.toOrgId));
    const [o] = await this.db.select({ code: opportunities.code }).from(opportunities).where(eq(opportunities.id, inv.opportunityId));
    await this.notifyOrg(inv.fromOrgId, `${me?.n ?? 'A partner'} declined your invitation for ${o?.code}`, b.reason ?? 'No reason given.', `/business-offers/${inv.opportunityId}`);
    return { ok: true };
  }

  // ------------------------------------------------------------------ 5–7. proposal room and agreement
  private async room(ctx: RequestContext, appId: string) {
    const [a] = await this.db.select().from(opportunityApplications).where(eq(opportunityApplications.id, appId)).limit(1);
    if (!a) throw new NotFoundException('Application not found');
    const r = await this.loadOffer(a.opportunityId);
    const mine = new Set(ctx.memberships.map((m) => m.organizationId));
    const side = mine.has(r.o.ownerOrgId) && ctx.orgId === r.o.ownerOrgId ? 'owner' : mine.has(a.organizationId) && ctx.orgId === a.organizationId ? 'applicant' : null;
    if (!side) throw new NotFoundException('Application not found');
    return { a, r, side: side as 'owner' | 'applicant', myOrg: ctx.orgId! };
  }

  @Get('collab/applications/:id/room')
  @RequireOrg()
  async getRoom(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) appId: string) {
    const { a, r, side, myOrg } = await this.room(ctx, appId);
    const rounds = await this.db.select().from(collabProposals).where(eq(collabProposals.applicationId, appId)).orderBy(collabProposals.round);
    const turn = nextProposalTurn(rounds, r.o.ownerOrgId, a.organizationId);
    const [applicant] = await this.db.select({ name: organizations.displayName, kyb: organizations.verificationStatus }).from(organizations).where(eq(organizations.id, a.organizationId));
    const accepted = rounds.find((x) => x.status === 'accepted');
    const contract = accepted?.contractId ? (await this.db.select().from(contracts).where(eq(contracts.id, accepted.contractId)).limit(1))[0] : undefined;
    const project = contract ? (await this.db.select().from(projects).where(eq(projects.contractId, contract.id)).limit(1))[0] : undefined;
    const invoices = project ? await this.db.select().from(projectInvoices).where(eq(projectInvoices.projectId, project.id)) : [];
    const canAct = this.manager(ctx, myOrg) || ctx.caps.has('contract.manage');
    const open = ['shortlisted', 'accepted'].includes(a.status) && !accepted;
    return {
      side, offer: this.present(r, ctx), application: { id: a.id, status: a.status, message: a.message, proposedValue: a.proposedValue, createdAt: a.createdAt, applicant: applicant?.name, applicantKyb: applicant?.kyb },
      rounds: rounds.map((x) => ({ id: x.id, round: x.round, from: x.fromOrgId === r.o.ownerOrgId ? 'owner' : 'applicant', mine: x.fromOrgId === myOrg, status: x.status, terms: x.terms as ProposalTerms, pricingLabel: PRICING_LABELS[(x.terms as ProposalTerms).pricingModel], createdAt: x.createdAt, decidedAt: x.decidedAt })),
      can: { propose: open && canAct && turn.canPropose.includes(myOrg), accept: open && canAct && turn.canAccept.includes(myOrg), decline: open && canAct && turn.canAccept.includes(myOrg), withdraw: open && canAct && rounds.some((x) => x.status === 'sent' && x.fromOrgId === myOrg) },
      waitingFor: !open ? null : rounds.some((x) => x.status === 'sent') ? (turn.canAccept.includes(myOrg) ? 'you' : 'them') : 'first_proposal',
      stage: project ? 'execution' : contract ? (contract.status === 'executed' ? 'agreement_signed' : 'agreement') : accepted ? 'agreement' : rounds.length ? 'proposal' : a.status === 'submitted' ? 'application' : 'shortlisted',
      agreement: contract ? { id: contract.id, code: contract.code, status: contract.status, value: contract.value, issuer: contract.issuerOrgId === myOrg ? 'you' : 'them' } : null,
      project: project ? { id: project.id, code: project.code, status: project.status } : null,
      money: this.money(rounds, contract?.value ?? null, invoices),
      prerequisite: a.status === 'submitted' ? (side === 'owner' ? 'Shortlist or accept this application to open the proposal room.' : 'The publisher will shortlist your application before proposals can be exchanged.') : null,
    };
  }

  /** Keep these four apart; they are not interchangeable revenue numbers. */
  private money(rounds: Proposal[], contractValue: number | null, invoices: (typeof projectInvoices.$inferSelect)[]) {
    const live = [...rounds].reverse().find((x) => x.status === 'sent' || x.status === 'accepted');
    return {
      pipelineValue: contractValue == null && live ? (live.terms as ProposalTerms).value : 0,
      contractValue: contractValue ?? 0,
      invoiced: invoices.reduce((s, i) => s + i.amount, 0),
      collected: invoices.filter((i) => i.status === 'paid').reduce((s, i) => s + i.amount, 0),
    };
  }

  @Post('collab/applications/:id/proposals')
  @RequireOrg()
  @Idempotent()
  @HttpCode(201)
  async propose(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) appId: string, @Body(body(CollabProposalSchema)) b: ProposalTerms) {
    const { a, r, myOrg } = await this.room(ctx, appId);
    if (!(this.manager(ctx, myOrg) || ctx.caps.has('contract.manage'))) throw new ForbiddenException('Only an owner, admin or contract manager can send proposals');
    if (!['shortlisted', 'accepted'].includes(a.status)) throw new ConflictException('Proposals open once the publisher shortlists or accepts the application');
    if (!OFFER_OPEN.includes(r.b.status as OfferStatus)) throw new ConflictException(`This offer is ${OFFER_STATUS_LABELS[r.b.status as OfferStatus].toLowerCase()}`);
    if (isRegulatedCategory(r.b.category)) throw new ConflictException('This category is discovery only. Agreements for business sales, acquisitions and investments are made outside COLLABIZ through a licensed channel.');
    if (b.startDate < today()) throw new BadRequestException('The start date cannot be in the past');
    const rounds = await this.db.select().from(collabProposals).where(eq(collabProposals.applicationId, appId)).orderBy(collabProposals.round);
    if (rounds.some((x) => x.status === 'accepted')) throw new ConflictException('A proposal has already been accepted');
    const turn = nextProposalTurn(rounds, r.o.ownerOrgId, a.organizationId);
    if (!turn.canPropose.includes(myOrg)) throw new ConflictException('Wait for the other party to respond to your proposal');
    const other = myOrg === r.o.ownerOrgId ? a.organizationId : r.o.ownerOrgId;
    const p = await this.db.transaction(async (tx) => {
      await tx.update(collabProposals).set({ status: 'superseded', decidedBy: ctx.userId, decidedAt: new Date() }).where(and(eq(collabProposals.applicationId, appId), eq(collabProposals.status, 'sent')));
      const [p] = await tx.insert(collabProposals).values({ applicationId: appId, opportunityId: r.o.id, round: rounds.length + 1, fromOrgId: myOrg, toOrgId: other, terms: b, createdBy: ctx.userId }).returning();
      if (r.b.status === 'active') await this.setOfferStatus(ctx, r.b, 'negotiating', {}, tx as unknown as Db);
      if (r.o.status === 'qualification') await this.opps.transition(ctx, r.o.id, 'proposal', 'Commercial proposal exchanged', tx as unknown as Db);
      await this.audit.record(ctx, { action: 'collab.proposal_sent', objectType: 'collab_proposal', objectId: p.id, after: { round: p.round, value: b.value, pricingModel: b.pricingModel } }, tx as unknown as Db);
      return p;
    });
    await this.notifyOrg(other, `${rounds.length ? 'Counter-proposal' : 'Proposal'} on ${r.o.code}`, `${PRICING_LABELS[b.pricingModel]}, ${inr(b.value)} over ${b.durationMonths} months. Review and respond.`, `/collab/room/${appId}`);
    return { id: p.id, round: p.round };
  }

  @Post('collab/proposals/:id/withdraw')
  @RequireOrg()
  @HttpCode(200)
  async withdraw(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const [p] = await this.db.select().from(collabProposals).where(eq(collabProposals.id, id)).limit(1);
    if (!p) throw new NotFoundException();
    const { myOrg } = await this.room(ctx, p.applicationId);
    if (p.fromOrgId !== myOrg || p.status !== 'sent') throw new ConflictException('Only your own open proposal can be withdrawn');
    await this.db.update(collabProposals).set({ status: 'withdrawn', decidedBy: ctx.userId, decidedAt: new Date() }).where(eq(collabProposals.id, id));
    await this.audit.record(ctx, { action: 'collab.proposal_withdrawn', objectType: 'collab_proposal', objectId: id });
    return { ok: true };
  }

  @Post('collab/proposals/:id/decline')
  @RequireOrg()
  @HttpCode(200)
  async decline(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ reason: z.string().trim().min(5).max(1000) }))) b: { reason: string }) {
    const [p] = await this.db.select().from(collabProposals).where(eq(collabProposals.id, id)).limit(1);
    if (!p) throw new NotFoundException();
    const { r, myOrg } = await this.room(ctx, p.applicationId);
    if (p.toOrgId !== myOrg || p.status !== 'sent') throw new ConflictException('Only an open proposal sent to you can be declined');
    await this.db.update(collabProposals).set({ status: 'declined', decidedBy: ctx.userId, decidedAt: new Date() }).where(eq(collabProposals.id, id));
    await this.audit.record(ctx, { action: 'collab.proposal_declined', objectType: 'collab_proposal', objectId: id, reason: b.reason });
    await this.notifyOrg(p.fromOrgId, `Proposal declined on ${r.o.code}`, b.reason, `/collab/room/${p.applicationId}`);
    return { ok: true };
  }

  /**
   * The receiving party accepts the live round. Both parties have now agreed the same terms, so the agreement is created in
   * Contracts with that version approved (the acceptance is the approval) and is ready for both parties to sign.
   */
  @Post('collab/proposals/:id/accept')
  @RequireOrg()
  @Idempotent()
  @HttpCode(200)
  async accept(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const [p] = await this.db.select().from(collabProposals).where(eq(collabProposals.id, id)).limit(1);
    if (!p) throw new NotFoundException();
    const { a, r, myOrg } = await this.room(ctx, p.applicationId);
    if (!(this.manager(ctx, myOrg) || ctx.caps.has('contract.manage'))) throw new ForbiddenException('Only an owner, admin or contract manager can accept');
    if (p.toOrgId !== myOrg) throw new ForbiddenException('Only the party that received this proposal can accept it');
    if (p.status !== 'sent') throw new ConflictException('This proposal is no longer open');
    if (!OFFER_OPEN.includes(r.b.status as OfferStatus)) throw new ConflictException('This offer is no longer open');
    const t = p.terms as ProposalTerms;
    const payer = t.payer === 'owner' ? r.o.ownerOrgId : a.organizationId;
    const provider = payer === r.o.ownerOrgId ? a.organizationId : r.o.ownerOrgId;
    const names = await this.db.select({ id: organizations.id, name: organizations.displayName }).from(organizations).where(inArray(organizations.id, [payer, provider]));
    const nm = (x: string) => names.find((n) => n.id === x)?.name ?? '—';
    const code = `CTR-${new Date().getUTCFullYear()}-${randomDigits(6)}`;
    const share = t.sharePercent != null ? ` (${t.sharePercent}% ${t.pricingModel === 'commission' ? 'commission on sales' : 'revenue share'})` : '';
    const text = [
      `COLLABORATION AGREEMENT — ${code}`, 'DRAFT TEMPLATE — SUBJECT TO LEGAL REVIEW BEFORE USE', '',
      `Client (pays): ${nm(payer)}`, `Provider (delivers): ${nm(provider)}`, `Reference: business offer ${r.o.code} — ${r.o.title} (${offerCategoryLabel(r.b.category)}), proposal round ${p.round}`, '',
      'Scope', t.scope, '', 'Deliverables', t.deliverables, '',
      'Consideration', `Pricing: ${PRICING_LABELS[t.pricingModel]}${share}. Total value for the term: ${inr(t.value)} (exclusive of applicable taxes).`, `Payment terms: ${t.paymentTerms}`, '',
      'Term', `${t.durationMonths} months from ${t.startDate}, unless ended earlier in writing.`, '',
      'General', 'Each party is responsible for its own taxes, licences and statutory compliance. Invoices are raised against certified milestones in the project created under this agreement. Disputes go first to the COLLABIZ Resolution Centre. COLLABIZ is not a party to this agreement and does not guarantee performance or payment.',
    ].join('\n');
    const contractId = await this.db.transaction(async (tx) => {
      const [u] = await tx.update(collabProposals).set({ status: 'accepted', decidedBy: ctx.userId, decidedAt: new Date() }).where(and(eq(collabProposals.id, id), eq(collabProposals.status, 'sent'))).returning();
      if (!u) throw new ConflictException('This proposal is no longer open');
      const [c] = await tx.insert(contracts).values({ code, kind: 'contract', title: `Collaboration agreement — ${r.o.title}`, issuerOrgId: payer, counterpartyOrgId: provider, value: t.value, status: 'approved', opportunityId: r.o.id, collabProposalId: id, createdBy: ctx.userId }).returning();
      const now = new Date();
      await tx.insert(contractVersions).values({ contractId: c.id, versionNo: 1, body: text, terms: { value: t.value, startDate: t.startDate, paymentTerms: t.paymentTerms, deliverables: t.deliverables }, bodyHash: sha256(text), changeNote: `Generated from proposal round ${p.round} accepted by both parties`, authorUserId: p.createdBy, submittedAt: now, approvedAt: now, approvedBy: ctx.userId, reviewNote: 'Terms proposed by one party and accepted by the other in the COLLABIZ proposal room' });
      await tx.update(collabProposals).set({ contractId: c.id }).where(eq(collabProposals.id, id));
      if (a.status === 'shortlisted') await tx.update(opportunityApplications).set({ status: 'accepted', decidedBy: ctx.userId, decisionReason: 'Proposal accepted', updatedAt: now }).where(eq(opportunityApplications.id, a.id));
      if (r.b.status === 'negotiating') await this.setOfferStatus(ctx, r.b, 'active', {}, tx as unknown as Db);
      if (r.o.status === 'proposal') await this.opps.transition(ctx, r.o.id, 'awarded', `Agreement ${code} generated`, tx as unknown as Db);
      await this.audit.record(ctx, { action: 'collab.proposal_accepted', objectType: 'collab_proposal', objectId: id, after: { contractId: c.id, code, value: t.value, payer, provider } }, tx as unknown as Db);
      return c.id;
    });
    for (const org of [payer, provider]) await this.notifyOrg(org, `Ready to sign: ${code}`, `The collaboration agreement for ${r.o.title} has been generated from the accepted proposal. Review and sign it.`, `/vault?contract=${contractId}`);
    return { contractId, code };
  }

  // ------------------------------------------------------------------ 8. my collaborations and earnings
  @Get('collab/workspace')
  @RequireOrg()
  async workspace(@Ctx() ctx: RequestContext) {
    const orgId = this.org(ctx);
    const apps = await this.db.select({ a: opportunityApplications, o: opportunities, b: businessOffers, owner: organizations.displayName }).from(opportunityApplications)
      .innerJoin(opportunities, eq(opportunities.id, opportunityApplications.opportunityId)).innerJoin(businessOffers, eq(businessOffers.opportunityId, opportunities.id)).innerJoin(organizations, eq(organizations.id, opportunities.ownerOrgId))
      .where(and(ne(opportunityApplications.status, 'withdrawn'), or(eq(opportunityApplications.organizationId, orgId), eq(opportunities.ownerOrgId, orgId)))).orderBy(desc(opportunityApplications.updatedAt)).limit(200);
    if (!apps.length) return { items: [], totals: { pipelineValue: 0, contractValue: 0, invoiced: 0, collected: 0, toReceive: 0, toPay: 0 } };
    const ids = apps.map((x) => x.a.id);
    const [rounds, partners] = await Promise.all([
      this.db.select().from(collabProposals).where(inArray(collabProposals.applicationId, ids)).orderBy(collabProposals.round),
      this.db.select({ id: organizations.id, name: organizations.displayName }).from(organizations).where(inArray(organizations.id, [...new Set(apps.map((x) => x.a.organizationId))])),
    ]);
    const cids = rounds.map((x) => x.contractId).filter(Boolean) as string[];
    const cs = cids.length ? await this.db.select().from(contracts).where(inArray(contracts.id, cids)) : [];
    const ps = cids.length ? await this.db.select().from(projects).where(inArray(projects.contractId, cids)) : [];
    const inv = ps.length ? await this.db.select().from(projectInvoices).where(inArray(projectInvoices.projectId, ps.map((p) => p.id))) : [];
    const totals = { pipelineValue: 0, contractValue: 0, invoiced: 0, collected: 0, toReceive: 0, toPay: 0 };
    const items = apps.map(({ a, o, b, owner }) => {
      const rs = rounds.filter((x) => x.applicationId === a.id);
      const acc = rs.find((x) => x.status === 'accepted');
      const c = acc ? cs.find((x) => x.id === acc.contractId) : undefined;
      const p = c ? ps.find((x) => x.contractId === c.id) : undefined;
      const m = this.money(rs, c?.value ?? null, p ? inv.filter((i) => i.projectId === p.id) : []);
      const role = c ? (c.counterpartyOrgId === orgId ? 'provider' : 'client') : null;
      totals.pipelineValue += m.pipelineValue; totals.contractValue += m.contractValue; totals.invoiced += m.invoiced; totals.collected += m.collected;
      if (role === 'provider') totals.toReceive += m.invoiced - m.collected; else if (role === 'client') totals.toPay += m.invoiced - m.collected;
      const live = rs.find((x) => x.status === 'sent');
      return {
        applicationId: a.id, offerId: o.id, code: o.code, title: o.title, category: offerCategoryLabel(b.category), side: o.ownerOrgId === orgId ? 'publisher' : 'applicant',
        counterparty: o.ownerOrgId === orgId ? partners.find((x) => x.id === a.organizationId)?.name : owner, applicationStatus: a.status, role,
        stage: p ? 'execution' : c ? (c.status === 'executed' ? 'agreement_signed' : 'agreement') : rs.length ? 'proposal' : a.status === 'submitted' ? 'application' : 'shortlisted',
        waitingOnYou: !!live && live.toOrgId === orgId, agreement: c ? { id: c.id, code: c.code, status: c.status } : null, project: p ? { id: p.id, code: p.code, status: p.status } : null, money: m, updatedAt: a.updatedAt,
      };
    });
    return { items, totals, note: 'Pipeline is the value of proposals not yet agreed. Contract value is signed or ready-to-sign agreements. Invoiced and collected come from certified project milestones. They are tracked separately and are not interchangeable.' };
  }
}

@Module({ imports: [OpportunitiesModule], controllers: [CollabController] })
export class CollabModule {}
