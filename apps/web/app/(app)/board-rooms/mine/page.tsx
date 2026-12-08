'use client';
import { ButtonLink, Card, EmptyState, LoadingState } from '@collabiz/ui';
import { ApiErrorView, Screen } from '@/components/Screen';
import { RoomCard, type RoomSummary } from '@/components/BoardRooms';
import { useQuery } from '@/lib/hooks';

/** My board rooms: rooms I own or am in, requests I sent, and invitations waiting for me. */
export default function MyBoardRooms() {
  const q = useQuery<RoomSummary[]>('/board-rooms/mine');
  const invited = q.data?.filter((r) => r.myStatus === 'invited') ?? [];
  const rest = q.data?.filter((r) => r.myStatus !== 'invited') ?? [];
  return (
    <Screen page={{ key: 'board-rooms-mine', title: 'My board rooms', access: 'authenticated' }} eyebrow="BOARD ROOMS"
      actions={<><ButtonLink href="/board-rooms" variant="secondary">Open rooms</ButtonLink> <ButtonLink href="/board-rooms/new">Create a board room</ButtonLink></>}>
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : !q.data.length ? (
        <Card><EmptyState icon="users" title="No board rooms yet" action={<ButtonLink href="/board-rooms/new">Create a board room</ButtonLink>}>Open a room for a deal, a project or an investment, or ask to join an open room.</EmptyState></Card>
      ) : (
        <div className="cz-dr-vars cz-stack" style={{ gap: 18 }}>
          {invited.length > 0 && <section aria-labelledby="inv-h"><h2 id="inv-h" style={{ fontSize: 17 }}>Invitations for you</h2><ul className="cz-br-cards">{invited.map((r) => <RoomCard key={r.id} r={r} />)}</ul></section>}
          {rest.length > 0 && <section aria-labelledby="mine-h"><h2 id="mine-h" style={{ fontSize: 17 }}>Your rooms and requests</h2><ul className="cz-br-cards">{rest.map((r) => <RoomCard key={r.id} r={r} />)}</ul></section>}
        </div>
      )}
    </Screen>
  );
}
