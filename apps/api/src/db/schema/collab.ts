/**
 * COLLAB — resource-first collaboration (Master Upgrade §5–§7). Business offers extend the canonical `opportunities`
 * record (route `partner_listing`) instead of creating a second opportunity store. Proposals hang off an application;
 * mutual acceptance generates the agreement in Contracts. Money in paise.
 */
import { pgTable, uuid, text, timestamp, jsonb, integer, bigint, boolean, date, doublePrecision, index, uniqueIndex } from 'drizzle-orm/pg-core';
import { sql } from 'drizzle-orm';
import { id, createdAt, updatedAt, organizations, users } from './core';
import { opportunities, opportunityApplications } from './opportunities';

/** What I have — one row per resource; an organisation can declare many. */
export const collabAssets = pgTable('collab_assets', {
  id: id(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  kind: text('kind').notNull(),
  title: text('title').notNull(),
  description: text('description').notNull(),
  city: text('city'),
  region: text('region'),
  country: text('country').notNull().default('IN'),
  capacity: doublePrecision('capacity'),
  sectors: text('sectors').array().notNull().default(sql`'{}'::text[]`),
  models: text('models').array().notNull().default(sql`'{}'::text[]`),
  available: boolean('available').notNull().default(true),
  visibility: text('visibility').notNull().default('verified_partners'), // private | verified_partners
  /** self_declared → evidence_submitted → verified (by Unite staff). Verification covers this resource only. */
  verification: text('verification').notNull().default('self_declared'),
  verifiedBy: uuid('verified_by').references(() => users.id),
  verifiedAt: timestamp('verified_at', { withTimezone: true }),
  archivedAt: timestamp('archived_at', { withTimezone: true }),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('collab_assets_org_idx').on(t.orgId), index('collab_assets_kind_idx').on(t.kind)]);

/** What I need. */
export const collabNeeds = pgTable('collab_needs', {
  id: id(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  kind: text('kind').notNull(),
  description: text('description').notNull(),
  sectors: text('sectors').array().notNull().default(sql`'{}'::text[]`),
  regions: text('regions').array().notNull().default(sql`'{}'::text[]`),
  zeroUpfrontOnly: boolean('zero_upfront_only').notNull().default(false),
  visibility: text('visibility').notNull().default('verified_partners'),
  archivedAt: timestamp('archived_at', { withTimezone: true }),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('collab_needs_org_idx').on(t.orgId)]);

/** Business-offer details for an opportunity published by a partner. One row per opportunity. */
export const businessOffers = pgTable('business_offers', {
  opportunityId: uuid('opportunity_id').primaryKey().references(() => opportunities.id),
  category: text('category').notNull(),
  side: text('side').notNull(), // offering | seeking
  status: text('status').notNull().default('draft'),
  expiresOn: date('expires_on').notNull(),
  upfrontRequired: boolean('upfront_required').notNull(),
  upfrontAmount: bigint('upfront_amount', { mode: 'number' }),
  eligibility: text('eligibility'),
  territory: text('territory'),
  assetIds: uuid('asset_ids').array().notNull().default(sql`'{}'::uuid[]`),
  uniteFirstConsent: boolean('unite_first_consent').notNull().default(false),
  uniteReviewUntil: timestamp('unite_review_until', { withTimezone: true }),
  uniteReviewOrgId: uuid('unite_review_org_id').references(() => organizations.id),
  /** Set when the first-look window ends (the Unite company passed, or the window lapsed) and the offer is listed for everyone. */
  uniteReleasedAt: timestamp('unite_released_at', { withTimezone: true }),
  uniteDecision: text('unite_decision'), // interested | pass
  uniteDecisionNote: text('unite_decision_note'),
  uniteDecidedAt: timestamp('unite_decided_at', { withTimezone: true }),
  reminded7At: timestamp('reminded_7_at', { withTimezone: true }),
  reminded1At: timestamp('reminded_1_at', { withTimezone: true }),
  /** What the moderator actually checked, shown to viewers (never a guarantee). */
  checks: text('checks').array().notNull().default(sql`'{}'::text[]`),
  moderationNote: text('moderation_note'),
  moderatedBy: uuid('moderated_by').references(() => users.id),
  moderatedAt: timestamp('moderated_at', { withTimezone: true }),
  renewals: integer('renewals').notNull().default(0),
  /** Who put it on the list: member (posted by a member), unite (entered by the Unite team) or agent (drafted by the deal agent from a public page). */
  source: text('source').notNull().default('member'),
  /** For agent deals: the public page it was found on, always shown to viewers. */
  sourceUrl: text('source_url'),
  sourceName: text('source_name'),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('business_offers_status_idx').on(t.status, t.expiresOn), index('business_offers_category_idx').on(t.category)]);

/** Commercial proposal rounds on an application. Rounds alternate; accepting a round generates the agreement. */
export const collabProposals = pgTable('collab_proposals', {
  id: id(),
  applicationId: uuid('application_id').notNull().references(() => opportunityApplications.id),
  opportunityId: uuid('opportunity_id').notNull().references(() => opportunities.id),
  round: integer('round').notNull(),
  fromOrgId: uuid('from_org_id').notNull().references(() => organizations.id),
  toOrgId: uuid('to_org_id').notNull().references(() => organizations.id),
  terms: jsonb('terms').notNull(),
  status: text('status').notNull().default('sent'), // sent | superseded | accepted | withdrawn | declined
  contractId: uuid('contract_id'),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  decidedBy: uuid('decided_by').references(() => users.id),
  decidedAt: timestamp('decided_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('collab_proposals_round_uq').on(t.applicationId, t.round), index('collab_proposals_opp_idx').on(t.opportunityId)]);

/** A publisher invites a specific verified partner to apply to an open offer. One invitation per offer and partner. */
export const collabInvitations = pgTable('collab_invitations', {
  id: id(),
  opportunityId: uuid('opportunity_id').notNull().references(() => opportunities.id),
  fromOrgId: uuid('from_org_id').notNull().references(() => organizations.id),
  toOrgId: uuid('to_org_id').notNull().references(() => organizations.id),
  message: text('message').notNull(),
  status: text('status').notNull().default('sent'), // sent | declined (applied / closed are derived)
  declineReason: text('decline_reason'),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  respondedBy: uuid('responded_by').references(() => users.id),
  respondedAt: timestamp('responded_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('collab_invitations_uq').on(t.opportunityId, t.toOrgId), index('collab_invitations_to_idx').on(t.toOrgId)]);

/** JOIN — an organisation's industry and the ways it wants to collaborate with Unite Group (drives its board). */
export const collabJoinProfiles = pgTable('collab_join_profiles', {
  orgId: uuid('org_id').primaryKey().references(() => organizations.id),
  sector: text('sector').notNull(),
  intents: text('intents').array().notNull().default(sql`'{}'::text[]`),
  about: text('about'),
  city: text('city'),
  /** Public business page (microsite) at /club/m/:slug — only when the member switches it on. */
  micrositePublic: boolean('microsite_public').notNull().default(false),
  slug: text('slug').unique(),
  country: text('country').notNull().default('IN'),
  /** Shareable code other members use to send this business an agreement (UIC-123456). */
  memberCode: text('member_code').unique(),
  updatedBy: uuid('updated_by').references(() => users.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
});

/** Unite Industry Club — a member's product submitted to be sold under the Unite Powertek brand (OEM), optionally with free power. */
export const clubProducts = pgTable('club_products', {
  id: id(),
  code: text('code').notNull().unique(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  name: text('name').notNull(),
  category: text('category').notNull(),
  sector: text('sector').notNull(),
  description: text('description').notNull(),
  brandOption: text('brand_option').notNull(), // unite_powertek | powered_by_unite
  powerFree: boolean('power_free').notNull().default(false),
  powerOffer: text('power_offer'),
  certifications: text('certifications').array().notNull().default(sql`'{}'::text[]`),
  monthlyCapacity: integer('monthly_capacity'),
  unit: text('unit'),
  mrp: bigint('mrp', { mode: 'number' }), // minor units of `currency`
  currency: text('currency').notNull().default('INR'),
  markets: text('markets').array().notNull().default(sql`'{}'::text[]`),
  originCountry: text('origin_country').notNull().default('IN'),
  status: text('status').notNull().default('draft'), // draft | submitted | licence_pending | approved | rejected | withdrawn
  /** Brand licence issued on Unite approval; the product is listed once both parties sign it. */
  contractId: uuid('contract_id'),
  checks: text('checks').array().notNull().default(sql`'{}'::text[]`),
  reviewNote: text('review_note'),
  reviewedBy: uuid('reviewed_by').references(() => users.id),
  reviewedAt: timestamp('reviewed_at', { withTimezone: true }),
  /** The Unite Powertek catalogue item created on approval (sold through the product-sales module). */
  catalogItemId: uuid('catalog_item_id'),
  history: jsonb('history').notNull().default(sql`'[]'::jsonb`),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('club_products_org_idx').on(t.orgId), index('club_products_status_idx').on(t.status)]);

/** Unite Industry Club — a member asks to buy green power; the energy desk handles it. */
export const clubPowerRequests = pgTable('club_power_requests', {
  id: id(),
  code: text('code').notNull().unique(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  need: text('need').notNull(),
  sanctionedLoadKw: doublePrecision('sanctioned_load_kw'),
  monthlyUnits: integer('monthly_units'),
  monthlyBill: bigint('monthly_bill', { mode: 'number' }), // paise
  state: text('state').notNull(),
  city: text('city').notNull(),
  note: text('note'),
  status: text('status').notNull().default('new'), // new | in_progress | proposal_sent | closed
  history: jsonb('history').notNull().default(sql`'[]'::jsonb`),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('club_power_org_idx').on(t.orgId)]);

/** Club agreements created from the Club templates (brand licences and member-to-member agreements); the contract itself lives in Contracts. */
export const clubAgreements = pgTable('club_agreements', {
  id: id(),
  contractId: uuid('contract_id').notNull().unique(),
  type: text('type').notNull(), // brand_licence | nda | distribution | mou
  templateCode: text('template_code').notNull(),
  templateVersion: integer('template_version').notNull(),
  /** True when the template version had no recorded counsel approval when this agreement was generated. */
  pilotDraft: boolean('pilot_draft').notNull(),
  fromOrgId: uuid('from_org_id').notNull().references(() => organizations.id),
  toOrgId: uuid('to_org_id').notNull().references(() => organizations.id),
  productId: uuid('product_id'),
  variables: jsonb('variables').notNull().default(sql`'{}'::jsonb`),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
}, (t) => [index('club_agreements_from_idx').on(t.fromOrgId), index('club_agreements_to_idx').on(t.toOrgId)]);

/** "Connect" on a business deal: an expression of interest. The deal owner accepts (contact details are then shared both ways) or declines. */
export const offerInterests = pgTable('offer_interests', {
  id: id(),
  reference: text('reference').notNull().unique(),
  opportunityId: uuid('opportunity_id').notNull().references(() => opportunities.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  bring: text('bring').notNull(),
  message: text('message'),
  status: text('status').notNull().default('sent'), // sent | accepted | declined | withdrawn
  decidedBy: uuid('decided_by').references(() => users.id),
  decidedAt: timestamp('decided_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('offer_interests_one_per_org').on(t.opportunityId, t.orgId), index('offer_interests_opp_idx').on(t.opportunityId)]);

/** Public pages the deal agent may read. A Unite administrator adds and enables each one; the agent only drafts deals for review. */
export const dealSources = pgTable('deal_sources', {
  id: id(),
  name: text('name').notNull(),
  url: text('url').notNull().unique(),
  kind: text('kind').notNull(), // government_notice | company_page
  /** The Unite Group company that owns the drafted deals and receives expressions of interest for them. */
  ownerOrgId: uuid('owner_org_id').notNull().references(() => organizations.id),
  enabled: boolean('enabled').notNull().default(false),
  approvedBy: uuid('approved_by').references(() => users.id),
  approvalNote: text('approval_note'),
  lastRunAt: timestamp('last_run_at', { withTimezone: true }),
  lastResult: text('last_result'),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
});

/**
 * Deal dashboard for one business deal: the owner's return projection, the protections offered, a market study with its
 * sources, and video links. Who gave each part is shown with it; the Unite team may mark the return figures as checked.
 */
export const dealDashboards = pgTable('deal_dashboards', {
  opportunityId: uuid('opportunity_id').primaryKey().references(() => opportunities.id),
  roi: jsonb('roi').$type<{ investment: number; monthlyRevenue: number; monthlyCost: number; startMonth: number; horizonMonths: number; basis: string } | null>(),
  roiCheckedBy: uuid('roi_checked_by').references(() => users.id),
  roiCheckedAt: timestamp('roi_checked_at', { withTimezone: true }),
  securities: jsonb('securities').$type<{ kind: string; detail: string; value?: string }[]>().notNull().default(sql`'[]'::jsonb`),
  market: jsonb('market').$type<{ size?: string; demand?: string; competition?: string; location?: string; sources: { label: string; url?: string }[] } | null>(),
  videos: jsonb('videos').$type<{ title: string; url: string }[]>().notNull().default(sql`'[]'::jsonb`),
  /** Whether viewers may ask the Unite team for an online session about this deal. */
  expertAvailable: boolean('expert_available').notNull().default(true),
  updatedBy: uuid('updated_by').references(() => users.id),
  updatedAt: updatedAt(),
});

/** Documents vault and pictures for a deal. Private storage; each file opens through a short signed link after an access check. */
export const dealFiles = pgTable('deal_files', {
  id: id(),
  opportunityId: uuid('opportunity_id').notNull().references(() => opportunities.id),
  kind: text('kind').notNull(), // presentation | pitch_deck | agreement | brochure | financials | licence | image | other
  title: text('title').notNull(),
  fileName: text('file_name').notNull(),
  objectKey: text('object_key').notNull(),
  sha256: text('sha256').notNull(),
  size: integer('size').notNull(),
  mime: text('mime').notNull(),
  access: text('access').notNull(), // public | members | after_connect
  uploadedBy: uuid('uploaded_by').notNull().references(() => users.id),
  createdAt: createdAt(),
}, (t) => [index('deal_files_opp_idx').on(t.opportunityId)]);

/** "Expert advice": a business asks for an online session about a deal; the Unite team schedules it in U meet. */
export const dealExpertSessions = pgTable('deal_expert_sessions', {
  id: id(),
  reference: text('reference').notNull().unique(),
  opportunityId: uuid('opportunity_id').notNull().references(() => opportunities.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  topic: text('topic').notNull(),
  preferred: jsonb('preferred').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  status: text('status').notNull().default('requested'), // requested | scheduled | done | cancelled
  meetingId: uuid('meeting_id'),
  startsAt: timestamp('starts_at', { withTimezone: true }),
  expertUserId: uuid('expert_user_id').references(() => users.id),
  note: text('note'),
  createdAt: createdAt(),
}, (t) => [index('deal_expert_opp_idx').on(t.opportunityId), index('deal_expert_status_idx').on(t.status)]);
