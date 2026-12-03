/**
 * Unite Solar — HT consumer leads (confidential DISCOM data). Personal fields (service number, name, address, phone,
 * e-mail) are stored encrypted with FIELD_ENCRYPTION_KEY; the service number also has a keyed hash for de-duplication.
 * Access needs an admin grant AND the module password; every view and contact reveal is written to an append-only log.
 */
import { pgTable, uuid, text, timestamp, integer, jsonb, index, uniqueIndex, boolean, doublePrecision } from 'drizzle-orm/pg-core';
import { sql } from 'drizzle-orm';
import { id, createdAt, updatedAt, users } from './core';

export const htImportBatches = pgTable('ht_import_batches', {
  id: id(),
  fileName: text('file_name').notNull(), source: text('source').notNull(),
  rows: integer('rows').notNull(), added: integer('added').notNull(), updated: integer('updated').notNull(), rejected: integer('rejected').notNull(),
  importedBy: uuid('imported_by').notNull().references(() => users.id),
  createdAt: createdAt(),
});

export const htConsumers = pgTable('ht_consumers', {
  id: id(),
  scnoHash: text('scno_hash').notNull(),
  scnoEnc: text('scno_enc').notNull(), nameEnc: text('name_enc').notNull(), addressEnc: text('address_enc'), phoneEnc: text('phone_enc'), emailEnc: text('email_enc'),
  category: integer('category'), voltageKv: integer('voltage_kv'), cmdKva: doublePrecision('cmd_kva'), govt: boolean('govt').notNull().default(false),
  industryType: text('industry_type'), energySales: doublePrecision('energy_sales'), demandRaw: doublePrecision('demand_raw'),
  circle: text('circle'), division: text('division'), section: text('section'),
  // Collected by the team (not in the source file)
  lat: doublePrecision('lat'), lng: doublePrecision('lng'),
  existingSolar: text('existing_solar').notNull().default('unknown'), existingSolarKw: doublePrecision('existing_solar_kw'), roofAreaSqm: doublePrecision('roof_area_sqm'),
  status: text('status').notNull().default('new'), assignedTo: uuid('assigned_to').references(() => users.id),
  batchId: uuid('batch_id').references(() => htImportBatches.id),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('ht_consumers_scno_uq').on(t.scnoHash), index('ht_consumers_circle_idx').on(t.circle, t.status), index('ht_consumers_assigned_idx').on(t.assignedTo)]);

/** Who may open the module (team, agents, consultants), optionally limited to circles. */
export const htAccessGrants = pgTable('ht_access_grants', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  role: text('role').notNull(),               // viewer | agent | manager
  circles: text('circles').array().notNull().default(sql`'{}'::text[]`),   // empty = all circles
  grantedBy: uuid('granted_by').notNull().references(() => users.id),
  expiresAt: timestamp('expires_at', { withTimezone: true }),
  revokedAt: timestamp('revoked_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [index('ht_access_grants_user_idx').on(t.userId)]);

/** The module password (scrypt hash only) and settings. One row. */
export const htVault = pgTable('ht_vault', {
  id: integer('id').primaryKey().default(1),
  passwordHash: text('password_hash'), passwordSetBy: uuid('password_set_by').references(() => users.id), passwordSetAt: timestamp('password_set_at', { withTimezone: true }),
  settings: jsonb('settings').$type<Record<string, unknown>>().notNull().default(sql`'{}'::jsonb`),
  updatedAt: updatedAt(),
});

/** Short-lived unlocks: the browser holds the token; only its hash is stored. Failed attempts are recorded too. */
export const htUnlocks = pgTable('ht_unlocks', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  tokenHash: text('token_hash'), ok: boolean('ok').notNull(), expiresAt: timestamp('expires_at', { withTimezone: true }),
  ip: text('ip'), createdAt: createdAt(),
}, (t) => [index('ht_unlocks_user_idx').on(t.userId, t.createdAt)]);

export const htVisits = pgTable('ht_visits', {
  id: id(),
  consumerId: uuid('consumer_id').notNull().references(() => htConsumers.id),
  scheduledAt: timestamp('scheduled_at', { withTimezone: true }).notNull(),
  agentUserId: uuid('agent_user_id').notNull().references(() => users.id),
  status: text('status').notNull().default('scheduled'),
  notes: text('notes'), outcome: jsonb('outcome').$type<Record<string, unknown>>(),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [index('ht_visits_agent_idx').on(t.agentUserId, t.scheduledAt), index('ht_visits_consumer_idx').on(t.consumerId)]);

export const htProposals = pgTable('ht_proposals', {
  id: id(),
  consumerId: uuid('consumer_id').notNull().references(() => htConsumers.id),
  segment: text('segment').notNull(),
  inputs: jsonb('inputs').$type<Record<string, unknown>>().notNull(),
  summary: jsonb('summary').$type<Record<string, unknown>>().notNull(),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
});

/** Append-only access log (database trigger refuses updates and deletes). */
export const htAccessLog = pgTable('ht_access_log', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  action: text('action').notNull(),           // unlock | unlock_failed | list | view | reveal_contact | proposal | visit | import | grant | password | purge | settings
  consumerId: uuid('consumer_id'),
  detail: jsonb('detail').$type<Record<string, unknown>>(),
  ip: text('ip'),
  createdAt: createdAt(),
}, (t) => [index('ht_access_log_user_idx').on(t.userId, t.createdAt), index('ht_access_log_consumer_idx').on(t.consumerId)]);
