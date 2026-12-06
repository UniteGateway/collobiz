/**
 * Unite Product Factory — catalogue of base products and markets, the ideas made by combining them with energy options,
 * member interest in each idea and a log of every scan. See packages/types/src/product-factory.ts for the rules.
 */
import { pgTable, uuid, text, timestamp, integer, jsonb, index, uniqueIndex, boolean, doublePrecision } from 'drizzle-orm/pg-core';
import { sql } from 'drizzle-orm';
import { id, createdAt, updatedAt, users, organizations } from './core';
import { vaiOpportunities } from './venture-ai';

export const pfProducts = pgTable('pf_products', {
  id: id(),
  name: text('name').notNull(), category: text('category').notNull(), description: text('description').notNull(),
  keywords: text('keywords').array().notNull().default(sql`'{}'::text[]`),
  energyFit: text('energy_fit').array().notNull().default(sql`'{}'::text[]`),
  loadKw: doublePrecision('load_kw'), hoursPerDay: doublePrecision('hours_per_day'), loadSource: text('load_source'),
  active: boolean('active').notNull().default(true),
  createdBy: uuid('created_by').references(() => users.id),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('pf_products_name_uq').on(t.name)]);

export const pfMarkets = pgTable('pf_markets', {
  code: text('code').primaryKey(),
  name: text('name').notNull(), country: text('country').notNull(), region: text('region'),
  keywords: text('keywords').array().notNull().default(sql`'{}'::text[]`),
  peakSunHours: doublePrecision('peak_sun_hours'), sunSource: text('sun_source'),
  active: boolean('active').notNull().default(true),
  createdAt: createdAt(), updatedAt: updatedAt(),
});

export const pfIdeas = pgTable('pf_ideas', {
  id: id(),
  code: text('code').notNull().unique(),
  productId: uuid('product_id').notNull().references(() => pfProducts.id),
  energy: text('energy').notNull(),
  marketCode: text('market_code').notNull().references(() => pfMarkets.code),
  title: text('title').notNull(), pitch: text('pitch').notNull(),
  score: integer('score').notNull().default(0),
  scoreDetail: jsonb('score_detail').notNull().default(sql`'{}'::jsonb`),
  evidence: jsonb('evidence').notNull().default(sql`'[]'::jsonb`),
  sizing: jsonb('sizing'),
  status: text('status').notNull().default('new'), // new | shortlisted | published | rejected
  statusNote: text('status_note'), statusBy: uuid('status_by').references(() => users.id), statusAt: timestamp('status_at', { withTimezone: true }),
  // AI concept draft (advisory text, labelled with the model that wrote it)
  aiDraft: text('ai_draft'), aiProvider: text('ai_provider'), aiModel: text('ai_model'), aiAt: timestamp('ai_at', { withTimezone: true }),
  ventureOpportunityId: uuid('venture_opportunity_id').references(() => vaiOpportunities.id),
  firstSeenAt: timestamp('first_seen_at', { withTimezone: true }).notNull().defaultNow(),
  lastScanAt: timestamp('last_scan_at', { withTimezone: true }).notNull().defaultNow(),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('pf_ideas_combo_uq').on(t.productId, t.energy, t.marketCode), index('pf_ideas_status_score_idx').on(t.status, t.score)]);

export const pfInterests = pgTable('pf_interests', {
  id: id(),
  ideaId: uuid('idea_id').notNull().references(() => pfIdeas.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  role: text('role').notNull(), note: text('note'),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('pf_interests_uq').on(t.ideaId, t.orgId, t.role)]);

export const pfRuns = pgTable('pf_runs', {
  id: id(),
  trigger: text('trigger').notNull(), // schedule | manual
  status: text('status').notNull().default('running'), // running | ok | failed
  signals: integer('signals').notNull().default(0), candidates: integer('candidates').notNull().default(0),
  added: integer('added').notNull().default(0), updated: integer('updated').notNull().default(0), drafted: integer('drafted').notNull().default(0),
  error: text('error'), startedBy: uuid('started_by').references(() => users.id),
  startedAt: timestamp('started_at', { withTimezone: true }).notNull().defaultNow(), finishedAt: timestamp('finished_at', { withTimezone: true }),
});
