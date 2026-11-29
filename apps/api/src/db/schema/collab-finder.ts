/**
 * Smart Collab Finder — programmes, saved collaboration intents, versioned match runs with their explained candidates,
 * saved searches (alerts) and programme applications with an append-only status history.
 * Reuses organizations, users, memberships, notifications, audit events and ACTION OS.
 * Business types, goals and resources are stored as code arrays (GIN-indexed) rather than one join table per list:
 * they come from the fixed shared taxonomy and are always read together with the intent.
 */
import { pgTable, uuid, text, timestamp, integer, jsonb, index, uniqueIndex, boolean, numeric } from 'drizzle-orm/pg-core';
import { sql } from 'drizzle-orm';
import { id, createdAt, updatedAt, organizations, users } from './core';

export const collabPrograms = pgTable('collab_programs', {
  id: id(),
  code: text('code').notNull().unique(),
  title: text('title').notNull(), company: text('company').notNull(), summary: text('summary').notNull(),
  kind: text('kind').notNull(), // module | programme
  model: text('model').notNull(), category: text('category').notNull(), coverage: text('coverage').notNull(),
  states: text('states').array().notNull().default(sql`'{}'::text[]`),
  benefits: jsonb('benefits').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  eligibility: text('eligibility').notNull(), terms: text('terms'),
  businessTypes: text('business_types').array().notNull().default(sql`'{}'::text[]`),
  goals: text('goals').array().notNull().default(sql`'{}'::text[]`),
  resources: text('resources').array().notNull().default(sql`'{}'::text[]`),
  requires: text('requires').array().notNull().default(sql`'{}'::text[]`),
  requiresVerified: boolean('requires_verified').notNull().default(false),
  action: text('action').notNull(), href: text('href').notNull(), applyHref: text('apply_href'),
  photo: text('photo').notNull(), imageKey: text('image_key'),
  status: text('status').notNull().default('coming_soon'), statusNote: text('status_note'),
  capacity: integer('capacity'),
  managerOrgId: uuid('manager_org_id').references(() => organizations.id), managerUserId: uuid('manager_user_id').references(() => users.id),
  documents: jsonb('documents').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
  questions: jsonb('questions').$type<{ key: string; label: string; type: string; options?: string[]; required?: boolean }[]>().notNull().default(sql`'[]'::jsonb`),
  weights: jsonb('weights').$type<{ type?: number; goal?: number; resource?: number; location?: number }>(),
  unite: boolean('unite').notNull().default(false),
  published: boolean('published').notNull().default(true),
  updatedBy: uuid('updated_by').references(() => users.id),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [index('collab_programs_status_idx').on(t.status, t.published)]);

/** What an organisation told the finder. A new version is written on every save; matches refer to the version they used. */
export const collabIntents = pgTable('collab_intents', {
  id: id(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  businessTypes: text('business_types').array().notNull().default(sql`'{}'::text[]`),
  goals: text('goals').array().notNull().default(sql`'{}'::text[]`),
  resources: text('resources').array().notNull().default(sql`'{}'::text[]`),
  details: jsonb('details').$type<Record<string, Record<string, string | number>>>().notNull().default(sql`'{}'::jsonb`),
  note: text('note'),
  inferred: jsonb('inferred').$type<{ businessTypes: string[]; goals: string[]; resources: string[]; engine: string }>(),
  state: text('state'),
  version: integer('version').notNull().default(1),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [index('collab_intents_org_idx').on(t.orgId, t.createdAt), index('collab_intents_types_gin').using('gin', t.businessTypes), index('collab_intents_goals_gin').using('gin', t.goals)]);

export const collabMatchRuns = pgTable('collab_match_runs', {
  id: id(),
  intentId: uuid('intent_id').notNull().references(() => collabIntents.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  engine: text('engine').notNull(), // rules | rules+ai
  rulesVersion: text('rules_version').notNull(),
  candidates: integer('candidates').notNull().default(0),
  createdAt: createdAt(),
}, (t) => [index('collab_match_runs_org_idx').on(t.orgId, t.createdAt)]);

/** One explained candidate of a run. `reasons` is the explanation; `missing` the capabilities or steps still needed. */
export const collabMatchCandidates = pgTable('collab_match_candidates', {
  id: id(),
  runId: uuid('run_id').notNull().references(() => collabMatchRuns.id),
  kind: text('kind').notNull(), // program | offer
  ref: text('ref').notNull(),
  rank: integer('rank').notNull(),
  points: integer('points').notNull(), fit: text('fit').notNull(),
  eligible: boolean('eligible').notNull(), actionable: boolean('actionable').notNull(),
  reasons: jsonb('reasons').$type<{ code: string; text: string; points: number }[]>().notNull(),
  missing: jsonb('missing').$type<string[]>().notNull().default(sql`'[]'::jsonb`),
}, (t) => [index('collab_match_candidates_run_idx').on(t.runId, t.rank)]);

export const collabSavedSearches = pgTable('collab_saved_searches', {
  id: id(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  intentId: uuid('intent_id').notNull().references(() => collabIntents.id),
  name: text('name').notNull(),
  alerts: boolean('alerts').notNull().default(true),
  seen: text('seen').array().notNull().default(sql`'{}'::text[]`), // candidate refs already reported, so alerts carry only new ones
  lastAlertedAt: timestamp('last_alerted_at', { withTimezone: true }),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('collab_saved_searches_org_uq').on(t.orgId, t.userId)]);

export const collabApplications = pgTable('collab_applications', {
  id: id(),
  code: text('code').notNull().unique(),
  programId: uuid('program_id').notNull().references(() => collabPrograms.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  intentId: uuid('intent_id').references(() => collabIntents.id),
  runId: uuid('run_id').references(() => collabMatchRuns.id),
  answers: jsonb('answers').$type<Record<string, string | number>>().notNull().default(sql`'{}'::jsonb`),
  /** Profile fields reused from KYC/KYB at submission, so the manager reviews exactly what was shared. */
  profile: jsonb('profile').$type<Record<string, string | null>>().notNull().default(sql`'{}'::jsonb`),
  consentAt: timestamp('consent_at', { withTimezone: true }),
  status: text('status').notNull().default('draft'),
  requestNote: text('request_note'),
  submittedAt: timestamp('submitted_at', { withTimezone: true }),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [
  index('collab_applications_org_idx').on(t.orgId, t.createdAt), index('collab_applications_program_idx').on(t.programId, t.status),
  // One live application per organisation and programme (duplicate prevention in the database as well as the API).
  uniqueIndex('collab_applications_live_uq').on(t.programId, t.orgId).where(sql`status not in ('rejected', 'withdrawn', 'ineligible')`),
]);

/** Append-only (DB trigger) status history of an application. */
export const collabApplicationEvents = pgTable('collab_application_events', {
  id: id(),
  applicationId: uuid('application_id').notNull().references(() => collabApplications.id),
  fromStatus: text('from_status'), toStatus: text('to_status').notNull(),
  byUserId: uuid('by_user_id').notNull().references(() => users.id),
  byRole: text('by_role').notNull(), // applicant | manager
  note: text('note'),
  createdAt: createdAt(),
}, (t) => [index('collab_application_events_app_idx').on(t.applicationId, t.createdAt)]);

// ------------------------------------------------------------------ Trust Score snapshots (one per organisation per day)
export const trustScores = pgTable('trust_scores', {
  id: id(),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  day: text('day').notNull(),
  score: integer('score').notNull(), band: text('band').notNull(), confidence: text('confidence').notNull(),
  components: jsonb('components').$type<{ key: string; points: number; max: number }[]>().notNull(),
  computedAt: timestamp('computed_at', { withTimezone: true }).notNull().defaultNow(),
}, (t) => [uniqueIndex('trust_scores_org_day_uq').on(t.orgId, t.day)]);

// ------------------------------------------------------------------ WhatsApp Collab
/** A member's WhatsApp number, linked by sending a one-time code from that number (proves ownership). */
export const waLinks = pgTable('wa_links', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  phone: text('phone'),
  linkCode: text('link_code'), linkCodeExpires: timestamp('link_code_expires', { withTimezone: true }),
  linkedAt: timestamp('linked_at', { withTimezone: true }), optedOutAt: timestamp('opted_out_at', { withTimezone: true }),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('wa_links_user_uq').on(t.userId), uniqueIndex('wa_links_phone_uq').on(t.phone).where(sql`phone is not null`), index('wa_links_code_idx').on(t.linkCode)]);

/** Conversation state per number (what was asked last and the answers so far). */
export const waSessions = pgTable('wa_sessions', {
  phone: text('phone').primaryKey(),
  userId: uuid('user_id').references(() => users.id),
  state: jsonb('state').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  lastInboundAt: timestamp('last_inbound_at', { withTimezone: true }),
  updatedAt: updatedAt(),
});

/** Every message in and out. Outbound rows say whether the provider accepted them or the provider is not connected. */
export const waMessages = pgTable('wa_messages', {
  id: id(),
  phone: text('phone').notNull(),
  userId: uuid('user_id').references(() => users.id),
  direction: text('direction').notNull(), // in | out
  body: text('body').notNull(),
  providerMessageId: text('provider_message_id'),
  status: text('status').notNull(), // received | sent | not_connected | failed | simulated
  error: text('error'),
  createdAt: createdAt(),
}, (t) => [index('wa_messages_phone_idx').on(t.phone, t.createdAt), uniqueIndex('wa_messages_provider_uq').on(t.providerMessageId).where(sql`provider_message_id is not null and direction = 'in'`)]);

// ------------------------------------------------------------------ Public opportunity feed (official sources, read daily)
/** An approved public source the daily job reads. Enabling one records who approved reading it and why. */
export const webSources = pgTable('web_sources', {
  code: text('code').primaryKey(),
  name: text('name').notNull(), kind: text('kind').notNull(), // tenders | scheme
  url: text('url').notNull(), homepage: text('homepage').notNull(),
  enabled: boolean('enabled').notNull().default(false), autoPublish: boolean('auto_publish').notNull().default(false),
  approvalNote: text('approval_note'), approvedBy: uuid('approved_by').references(() => users.id), approvedAt: timestamp('approved_at', { withTimezone: true }),
  lastRunAt: timestamp('last_run_at', { withTimezone: true }), lastStatus: text('last_status'), lastError: text('last_error'), lastFound: integer('last_found'),
  contentHash: text('content_hash'),
  // BIE: which agent owns it, how reliable it is, and the IST time it runs each day.
  agent: text('agent').notNull().default('tender'), reliability: text('reliability').notNull().default('official_portal'), region: text('region').notNull().default('India'),
  runAtIst: text('run_at_ist').notNull().default('06:30'),
  createdAt: createdAt(), updatedAt: updatedAt(),
});

/** One opportunity found at a source. Shown to members only once approved (or auto-published), always with its source link. */
export const webItems = pgTable('web_items', {
  id: id(),
  sourceCode: text('source_code').notNull().references(() => webSources.code),
  externalId: text('external_id').notNull(),
  kind: text('kind').notNull(), // tender | scheme | scheme_update
  title: text('title').notNull(), summary: text('summary'), organisation: text('organisation'), refNo: text('ref_no'),
  url: text('url').notNull(),
  publishedOn: text('published_on'), closesOn: text('closes_on'),
  sector: text('sector'), goals: text('goals').array().notNull().default(sql`'{}'::text[]`), businessTypes: text('business_types').array().notNull().default(sql`'{}'::text[]`),
  state: text('state'),
  // BIE fields. Values only as published by the source; missing stays null and is shown as "Not disclosed".
  categories: text('categories').array().notNull().default(sql`'{}'::text[]`),
  country: text('country'), city: text('city'),
  valueAmount: numeric('value_amount', { mode: 'number' }), valueCurrency: text('value_currency'),
  quantity: text('quantity'), eligibility: text('eligibility'),
  contactName: text('contact_name'), contactEmail: text('contact_email'), contactPhone: text('contact_phone'), // official public contact listed by the source
  documents: jsonb('documents').$type<{ label: string; url: string }[]>().notNull().default(sql`'[]'::jsonb`),
  quality: integer('quality').notNull().default(0), qualityParts: jsonb('quality_parts').$type<Record<string, number>>().notNull().default(sql`'{}'::jsonb`),
  verification: text('verification').notNull().default('source_checked'), // source_checked | pending | flagged
  // Optional English summary written by the configured AI model (labelled as a draft; never replaces source fields).
  aiSummary: text('ai_summary'), aiModel: text('ai_model'), aiSummaryAt: timestamp('ai_summary_at', { withTimezone: true }),
  lastCheckedAt: timestamp('last_checked_at', { withTimezone: true }).notNull().defaultNow(),
  status: text('status').notNull().default('pending'), // pending | approved | rejected | expired
  reviewNote: text('review_note'), reviewedBy: uuid('reviewed_by').references(() => users.id), reviewedAt: timestamp('reviewed_at', { withTimezone: true }),
  firstSeenAt: timestamp('first_seen_at', { withTimezone: true }).notNull().defaultNow(), lastSeenAt: timestamp('last_seen_at', { withTimezone: true }).notNull().defaultNow(),
  contentHash: text('content_hash').notNull(),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('web_items_source_ext_uq').on(t.sourceCode, t.externalId), index('web_items_status_idx').on(t.status, t.closesOn)]);

export const webRuns = pgTable('web_runs', {
  id: id(),
  sourceCode: text('source_code').notNull().references(() => webSources.code),
  trigger: text('trigger').notNull(), // schedule | manual
  status: text('status').notNull(), // ok | failed | blocked_by_robots | unchanged
  found: integer('found').notNull().default(0), added: integer('added').notNull().default(0), updated: integer('updated').notNull().default(0), expired: integer('expired').notNull().default(0),
  error: text('error'),
  startedAt: timestamp('started_at', { withTimezone: true }).notNull().defaultNow(), finishedAt: timestamp('finished_at', { withTimezone: true }),
}, (t) => [index('web_runs_source_idx').on(t.sourceCode, t.startedAt)]);

/** One personalised morning digest per member per day (keeps the 08:00 IST notice idempotent). */
export const bieDigests = pgTable('bie_digests', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  day: text('day').notNull(),
  items: integer('items').notNull().default(0),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('bie_digests_user_day_uq').on(t.userId, t.day)]);
