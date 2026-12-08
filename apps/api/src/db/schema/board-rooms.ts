/**
 * Board Rooms: a standing room for a business deal, a project or an investor–startup discussion. Its owner decides who
 * is in. Open rooms are listed and anyone may ask to join; invite-only rooms are hidden; one-on-one rooms hold two
 * people. Messages are encrypted at rest; a proposal is a message the other side accepts or declines. "Go live" opens
 * a U meet video meeting for the members. After an agreement is signed, either party opens a private room for both.
 */
import { pgTable, uuid, text, timestamp, boolean, index, uniqueIndex } from 'drizzle-orm/pg-core';
import { id, createdAt, updatedAt, organizations, users } from './core';
import { opportunities } from './opportunities';
import { contracts } from './contracts';
import { meetings } from './comms';

export const boardRooms = pgTable('board_rooms', {
  id: id(),
  code: text('code').notNull().unique(),
  title: text('title').notNull(),
  purpose: text('purpose').notNull(),
  kind: text('kind').notNull(), // deal | project | investor | general
  access: text('access').notNull(), // open | invite | one_on_one
  /** Joiners agree to keep the discussion confidential (recorded per member). */
  confidential: boolean('confidential').notNull().default(false),
  ownerUserId: uuid('owner_user_id').notNull().references(() => users.id),
  ownerOrgId: uuid('owner_org_id').notNull().references(() => organizations.id),
  opportunityId: uuid('opportunity_id').references(() => opportunities.id),
  contractId: uuid('contract_id').references(() => contracts.id),
  status: text('status').notNull().default('active'), // active | closed
  liveMeetingId: uuid('live_meeting_id').references(() => meetings.id),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
}, (t) => [index('board_rooms_status_idx').on(t.status, t.access), index('board_rooms_opp_idx').on(t.opportunityId), index('board_rooms_contract_idx').on(t.contractId)]);

export const boardRoomMembers = pgTable('board_room_members', {
  id: id(),
  roomId: uuid('room_id').notNull().references(() => boardRooms.id),
  userId: uuid('user_id').notNull().references(() => users.id),
  orgId: uuid('org_id').notNull().references(() => organizations.id),
  role: text('role').notNull().default('member'), // owner | member
  status: text('status').notNull(), // requested | invited | active | declined | removed | left
  /** What the person said when asking to join, or the owner's invitation note. */
  note: text('note'),
  invitedBy: uuid('invited_by').references(() => users.id),
  confidentialityAcceptedAt: timestamp('confidentiality_accepted_at', { withTimezone: true }),
  decidedBy: uuid('decided_by').references(() => users.id),
  decidedAt: timestamp('decided_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [uniqueIndex('board_room_members_uq').on(t.roomId, t.userId), index('board_room_members_user_idx').on(t.userId)]);

export const boardRoomMessages = pgTable('board_room_messages', {
  id: id(),
  roomId: uuid('room_id').notNull().references(() => boardRooms.id),
  userId: uuid('user_id').references(() => users.id),
  orgId: uuid('org_id').references(() => organizations.id),
  kind: text('kind').notNull().default('message'), // message | proposal | system
  /** Encrypted (AES-256-GCM, common/crypto encryptField). */
  body: text('body').notNull(),
  proposalStatus: text('proposal_status'), // open | accepted | declined | withdrawn
  answeredBy: uuid('answered_by').references(() => users.id),
  answeredAt: timestamp('answered_at', { withTimezone: true }),
  createdAt: createdAt(),
}, (t) => [index('board_room_messages_room_idx').on(t.roomId, t.createdAt)]);
