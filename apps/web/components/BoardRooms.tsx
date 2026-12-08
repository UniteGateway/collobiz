'use client';
import Link from 'next/link';
import { Icon } from '@collabiz/ui';

export interface RoomSummary {
  id: string; code: string; title: string; purpose: string; kind: string; kindLabel: string; access: 'open' | 'invite' | 'one_on_one'; accessLabel: string;
  confidential: boolean; status: 'active' | 'closed'; createdAt: string; owner: string; members: number; deal: { id: string; title: string } | null; live: boolean;
  myStatus?: string | null; role?: string; requests?: number;
}
export interface Message {
  id: string; kind: 'message' | 'proposal' | 'system'; body: string; name: string | null; org: string | null; mine: boolean; at: string;
  proposal: { status: 'open' | 'accepted' | 'declined' | 'withdrawn'; answeredAt: string | null; canAnswer: boolean; canWithdraw: boolean } | null;
}
export interface RoomDetail extends Omit<RoomSummary, 'members' | 'requests'> {
  contract: { id: string; code: string } | null; confidentiality: string | null; notice: string | null;
  me: { signedIn: boolean; hasOrg: boolean; status: string | null; role: string | null; note: string | null; canRequest: boolean };
  members: { id?: string; userId?: string; name: string; org?: string; role: string; joinedAt?: string | null; confidentialityAccepted?: boolean }[];
  requests: { id: string; name: string; org: string; note: string | null; at: string }[];
  invited: { id: string; name: string; org: string; at: string }[];
  messages: Message[]; liveRoom: { meetingId: string; room: string; until: string } | null; seatsLeft?: number | null;
}

export const MY_STATUS: Record<string, string> = { active: 'You are in', requested: 'Request sent', invited: 'You are invited', declined: 'Not accepted', left: 'You left', removed: 'Removed' };
export const ACCESS_ICON = { open: 'users', invite: 'lock', one_on_one: 'user' } as const;
export const ago = (s: string) => {
  const m = Math.round((Date.now() - new Date(s).getTime()) / 60000);
  return m < 1 ? 'just now' : m < 60 ? `${m} min ago` : m < 1440 ? `${Math.round(m / 60)} h ago` : new Date(s).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' });
};

/** One board room in a list. */
export function RoomCard({ r }: { r: RoomSummary }) {
  return (
    <li className="cz-br-card" data-room-card={r.code}>
      <div className="cz-br-card-top">
        <span className="cz-br-tag">{r.kindLabel}</span>
        <span className="cz-br-tag ghost"><Icon name={ACCESS_ICON[r.access] ?? 'users'} size={12} />{r.accessLabel}</span>
        {r.confidential && <span className="cz-br-tag ghost"><Icon name="lock" size={12} />Confidential</span>}
        {r.live && <span className="cz-br-live" data-room-live><i />Live now</span>}
        {r.status === 'closed' && <span className="cz-br-tag ghost">Closed</span>}
      </div>
      <h3><Link href={`/board-rooms/${r.id}`}>{r.title}</Link></h3>
      <p>{r.purpose}</p>
      {r.deal && <p className="cz-br-deal"><Icon name="briefcase" size={13} />For the deal <Link href={`/deals/${r.deal.id}`}>{r.deal.title}</Link></p>}
      <footer>
        <span>{r.owner} · {r.members} {r.members === 1 ? 'member' : 'members'}</span>
        {r.myStatus ? <strong>{r.role === 'owner' ? (r.requests ? `${r.requests} waiting for you` : 'Your room') : MY_STATUS[r.myStatus] ?? r.myStatus}</strong> : <Link href={`/board-rooms/${r.id}`}>Open <Icon name="arrow" size={13} /></Link>}
      </footer>
    </li>
  );
}
