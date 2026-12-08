'use client';
import { Suspense } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { BOARD_ROOM_KINDS } from '@collabiz/types';
import { Icon, Skeleton, type IconName } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { RoomCard, type RoomSummary } from '@/components/BoardRooms';
import { PmGlow, PmHero } from '@/components/Premium';

const HOW: [IconName, string, string][] = [
  ['plus', 'Anyone opens a room', 'For a business deal, a project, an investment or any business talk. Open rooms are listed here; invite-only and one-on-one rooms are private.'],
  ['users', 'The other side asks to join', 'They say who they are and why. You let them in, or not. Confidential rooms ask each person to agree to keep it confidential first.'],
  ['messages', 'Discuss and negotiate', 'Write in the room, make proposals the other side can accept or decline, and go live on video in U meet whenever you are ready.'],
  ['contracts', 'After signing, keep talking', 'Once both sides sign an agreement, either side opens a private room for the two businesses from the agreement.'],
];

function Rooms() {
  const sp = useSearchParams(); const router = useRouter();
  const kind = sp.get('kind') ?? '';
  const q = useQuery<RoomSummary[]>('/public/board-rooms', kind ? { kind } : undefined);
  const live = q.data?.filter((r) => r.live).length ?? 0;
  return (
    <div className="cz-dr pm-page" data-board-rooms-page>
      <PmHero eyebrow="Board Rooms" tone="gold" id="rooms-h1" title={<>Sit down with the other side and <PmGlow>close the deal.</PmGlow></>}
        lead="Open a board room for a business deal, a project or an investment. The other side asks to join, you let them in, and you discuss, negotiate and go live on video together. Keep it open, invite only, or one-on-one.">
        <div className="pm-ctas">
          <Link className="pm-btn pm-btn-glow" href="/board-rooms/new" data-create-room><Icon name="plus" size={16} />Create a board room</Link>
          <Link className="pm-btn pm-btn-glass" href="/board-rooms/mine">My board rooms</Link>
        </div>
        <ul className="pm-hero-facts" aria-label="Room types">
          <li><Icon name="globe" size={15} />Open</li><li><Icon name="lock" size={15} />Invite only</li><li><Icon name="users" size={15} />One-on-one</li><li><Icon name="messages" size={15} />Live on video in U meet</li>
        </ul>
      </PmHero>
      <div className="cz-dr-wrap">
        <ol className="cz-br-how" aria-label="How board rooms work">
          {HOW.map(([icon, t, x], i) => <li key={t}><span className="cz-br-step"><Icon name={icon} size={18} /></span><div><strong>{i + 1}. {t}</strong><p>{x}</p></div></li>)}
        </ol>
        <div className="cz-br-bar">
          <h2>Open rooms {q.data ? <span className="cz-muted" style={{ fontWeight: 500, fontSize: 15 }}>· {q.data.length}{live ? ` · ${live} live now` : ''}</span> : null}</h2>
          <nav className="cz-dr-vtabs" aria-label="Room type">
            <button type="button" aria-pressed={!kind} onClick={() => router.push('/board-rooms')}>All</button>
            {Object.entries(BOARD_ROOM_KINDS).map(([k, l]) => <button key={k} type="button" aria-pressed={kind === k} onClick={() => router.push(`/board-rooms?kind=${k}`)}>{l}</button>)}
          </nav>
        </div>
        {q.loading && !q.data ? <ul className="cz-br-cards">{[0, 1, 2].map((i) => <li key={i}><Skeleton height={200} /></li>)}</ul>
          : q.error ? <div className="cz-dr-empty">The board rooms could not be loaded. <button type="button" className="cz-link" onClick={q.reload}>Try again</button></div>
          : !q.data?.length ? (
            <div className="cz-dr-empty" data-rooms-empty><strong>{kind ? 'No open rooms of this type.' : 'No open board rooms yet.'}</strong> Be the first: <Link href="/board-rooms/new">create a board room</Link> for your deal, project or round. Invite-only and one-on-one rooms are not listed here.</div>
          ) : <ul className="cz-br-cards">{q.data.map((r) => <RoomCard key={r.id} r={r} />)}</ul>}
        <p className="cz-dr-note" style={{ margin: '22px 0 40px' }}>COLLABIZ provides the room. Each business decides what it shares and agrees. Investor rooms are for conversation only: COLLABIZ does not arrange or advise on investments.</p>
      </div>
    </div>
  );
}

/** Board Rooms: open rooms anyone can ask to join, and how rooms work. */
export default function BoardRoomsPage() {
  return <Suspense fallback={<div className="cz-dr"><div className="cz-dr-wrap" style={{ paddingTop: 40 }}><Skeleton height={300} /></div></div>}><Rooms /></Suspense>;
}
