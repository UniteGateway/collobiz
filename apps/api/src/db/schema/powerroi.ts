/**
 * POWERROI — saved renewable-energy investment projects. Inputs are stored as entered; results are recomputed from them
 * by the engine (@collabiz/powerroi) and the cached summary is refreshed on every save, tagged with the formula version.
 * Access: the creator, or members of the same organisation when the project is shared with the organisation.
 */
import { pgTable, uuid, text, timestamp, jsonb, index, boolean, uniqueIndex } from 'drizzle-orm/pg-core';
import { id, createdAt, updatedAt, organizations, users } from './core';

export const powerroiProjects = pgTable('powerroi_projects', {
  id: id(),
  orgId: uuid('org_id').references(() => organizations.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  name: text('name').notNull(),
  type: text('type').notNull(),                 // solar | wind | bess | hybrid | iex | solar_cost | loan | captive | boot
  sharedWithOrg: boolean('shared_with_org').notNull().default(false),
  country: text('country'), state: text('state'), location: text('location'), currency: text('currency').notNull().default('INR'),
  inputs: jsonb('inputs').$type<Record<string, unknown>>().notNull(),
  summary: jsonb('summary').$type<Record<string, number | null>>().notNull(),
  formulaVersion: text('formula_version').notNull(),
  archivedAt: timestamp('archived_at', { withTimezone: true }),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [index('powerroi_projects_user_idx').on(t.userId, t.updatedAt), index('powerroi_projects_org_idx').on(t.orgId)]);

/** Conservative / base / optimistic (or any named) assumption sets for a project. */
export const powerroiScenarios = pgTable('powerroi_scenarios', {
  id: id(),
  projectId: uuid('project_id').notNull().references(() => powerroiProjects.id),
  name: text('name').notNull(),
  inputs: jsonb('inputs').$type<Record<string, unknown>>().notNull(),
  summary: jsonb('summary').$type<Record<string, number | null>>().notNull(),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(), updatedAt: updatedAt(),
}, (t) => [uniqueIndex('powerroi_scenarios_uq').on(t.projectId, t.name)]);

/** Saved side-by-side comparisons. */
export const powerroiComparisons = pgTable('powerroi_comparisons', {
  id: id(),
  userId: uuid('user_id').notNull().references(() => users.id),
  orgId: uuid('org_id').references(() => organizations.id),
  name: text('name').notNull(),
  projectIds: uuid('project_ids').array().notNull(),
  createdAt: createdAt(),
});

/** Every report or export generated (PDF via print, Excel), for the project's history. */
export const powerroiReports = pgTable('powerroi_reports', {
  id: id(),
  projectId: uuid('project_id').notNull().references(() => powerroiProjects.id),
  kind: text('kind').notNull(),                 // xlsx | pdf | dpr | investor_proposal
  branding: text('branding').notNull().default('collabiz'),
  formulaVersion: text('formula_version').notNull(),
  createdBy: uuid('created_by').notNull().references(() => users.id),
  createdAt: createdAt(),
});

/** Default assumptions per calculator, managed by Unite administrators (merged over the engine defaults). */
export const powerroiAssumptions = pgTable('powerroi_assumptions', {
  type: text('type').primaryKey(),
  inputs: jsonb('inputs').$type<Record<string, unknown>>().notNull(),
  note: text('note'),
  updatedBy: uuid('updated_by').references(() => users.id),
  updatedAt: updatedAt(),
});

/** When a member turns a project into a business offer, what they chose to share (nothing is shared without it). */
export const powerroiShares = pgTable('powerroi_shares', {
  id: id(),
  projectId: uuid('project_id').notNull().references(() => powerroiProjects.id),
  purpose: text('purpose').notNull(),           // business_offer | investor_proposal | find_partners
  fields: text('fields').array().notNull(),
  approvedBy: uuid('approved_by').notNull().references(() => users.id),
  createdAt: createdAt(),
});
