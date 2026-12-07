/** Board Rooms: labels and request schemas shared by the API and the apps. */
import { z } from 'zod';

export const BOARD_ROOM_KINDS = { deal: 'Business deal', project: 'Project', investor: 'Investors & startups', general: 'General business' } as const;
export const BOARD_ROOM_ACCESS = {
  open: 'Open — listed; anyone can ask to join, you approve',
  invite: 'Invite only — hidden; you invite people',
  one_on_one: 'One-on-one — private, two people',
} as const;
export const BOARD_ROOM_ACCESS_SHORT = { open: 'Open', invite: 'Invite only', one_on_one: 'One-on-one' } as const;
export type BoardRoomKind = keyof typeof BOARD_ROOM_KINDS;
export type BoardRoomAccess = keyof typeof BOARD_ROOM_ACCESS;

export const BoardRoomSchema = z.object({
  title: z.string().trim().min(5, 'Give the room a name').max(140),
  purpose: z.string().trim().min(20, 'Say in a sentence or two what the room is for').max(2000),
  kind: z.enum(['deal', 'project', 'investor', 'general']),
  access: z.enum(['open', 'invite', 'one_on_one']),
  confidential: z.boolean().default(false),
  dealId: z.string().uuid().optional(),
});
export const BoardRoomJoinSchema = z.object({
  note: z.string().trim().min(10, 'Say who you are and why you want to join').max(1000),
  acceptConfidentiality: z.boolean().default(false),
});
export const BoardRoomInviteSchema = z.object({ email: z.string().trim().toLowerCase().email(), note: z.string().trim().max(1000).optional() });
export const BoardRoomAcceptSchema = z.object({ acceptConfidentiality: z.boolean().default(false) });
export const BoardRoomMessageSchema = z.object({ body: z.string().trim().min(1, 'Write a message').max(4000), kind: z.enum(['message', 'proposal']).default('message') });

export const BOARD_ROOM_CONFIDENTIALITY = 'I will keep what is shared in this room confidential, use it only to consider this business, and not pass it to anyone outside the room without the owner’s written consent.';
export const BOARD_ROOM_INVESTOR_NOTICE = 'COLLABIZ provides the room only. It does not arrange, advise on or handle investments. Any offer of shares or securities must follow the law and go through a licensed adviser.';
