'use client';
import { Suspense, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { BOARD_ROOM_ACCESS, BOARD_ROOM_INVESTOR_NOTICE, BOARD_ROOM_KINDS } from '@collabiz/types';
import { Alert, Button, Card, Checkbox, LoadingState, Select, TextArea, TextInput } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { send } from '@/components/Collab';
import { useMutation, useQuery } from '@/lib/hooks';

function NewRoom() {
  const sp = useSearchParams(); const router = useRouter();
  const dealId = sp.get('deal') ?? undefined;
  const deal = useQuery<{ id: string; title: string }>(dealId ? `/public/deals/${dealId}` : null);
  const [f, setF] = useState({ title: '', purpose: '', kind: 'deal', access: 'open', confidential: false });
  const create = useMutation(async () => { const r = await send<{ id: string }>('/board-rooms', { ...f, dealId }); router.push(`/board-rooms/${r.id}`); return r; });
  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>) => setF({ ...f, [k]: e.target.type === 'checkbox' ? (e.target as HTMLInputElement).checked : e.target.value });
  return (
    <Screen page={{ key: 'board-rooms-new', title: 'Create a board room', access: 'partner' }} eyebrow="BOARD ROOMS"
      description="A room to discuss and negotiate with the other side. You decide who comes in.">
      <Card>
        <form className="cz-stack" style={{ gap: 14, maxWidth: 680 }} data-form="board-room" noValidate onSubmit={(e) => { e.preventDefault(); create.run(); }}>
          {create.error && <Alert tone="danger">{create.error}</Alert>}
          {dealId && (deal.loading ? <LoadingState /> : deal.data ? <Alert tone="info" title="For your business deal">{deal.data.title}. The room will be shown on the deal’s dashboard while it is open.</Alert> : null)}
          <TextInput label="Room name" value={f.title} onChange={set('title')} error={create.fieldErrors.title} placeholder="For example: Warangal distribution partners" />
          <TextArea label="What is the room for?" rows={3} value={f.purpose} onChange={set('purpose')} error={create.fieldErrors.purpose} hint="People see this before they ask to join." />
          <Select label="Type" value={f.kind} onChange={set('kind')} options={Object.entries(BOARD_ROOM_KINDS).map(([value, label]) => ({ value, label }))} />
          <fieldset className="cz-br-access">
            <legend>Who can come in</legend>
            {Object.entries(BOARD_ROOM_ACCESS).map(([value, label]) => (
              <label key={value} data-access={value}>
                <input type="radio" name="access" value={value} checked={f.access === value} onChange={set('access')} />
                <span><strong>{label.split(' — ')[0]}</strong>{label.split(' — ')[1].replace(/^./, (c) => c.toUpperCase())}</span>
              </label>
            ))}
          </fieldset>
          <Checkbox label="Confidential: everyone agrees to keep what is shared confidential before they come in" checked={f.confidential} onChange={set('confidential')} />
          {f.kind === 'investor' && <Alert tone="warning">{BOARD_ROOM_INVESTOR_NOTICE}</Alert>}
          <div><Button type="submit" loading={create.pending} disabled={f.title.trim().length < 5 || f.purpose.trim().length < 20}>Create the room</Button></div>
        </form>
      </Card>
    </Screen>
  );
}

/** Create a board room (optionally for one of my business deals: ?deal=). */
export default function NewBoardRoomPage() {
  return <Suspense fallback={<LoadingState />}><NewRoom /></Suspense>;
}
