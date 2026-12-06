'use client';
import { useState } from 'react';
import { BannerHeader } from '@/components/Banner';
import { Alert, Button, Card, EmptyState, LoadingState, Segmented, StatusBadge, TextInput } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { webUrl } from '@/components/Workspace';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Session { id: string; reference: string; dealId: string; deal: string; organization: string; person: string; email: string; topic: string; preferred: string[]; status: string; statusLabel: string; startsAt: string | null; room: string | null; note: string | null; createdAt: string }
const when = (s: string) => new Date(s).toLocaleString('en-IN', { weekday: 'short', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });
const local = (iso: string) => { const d = new Date(iso); d.setMinutes(d.getMinutes() - d.getTimezoneOffset()); return d.toISOString().slice(0, 16); };
const TONE: Record<string, 'warning' | 'info' | 'success' | 'neutral'> = { requested: 'warning', scheduled: 'info', done: 'success', cancelled: 'neutral' };

/** Expert advice on business deals: businesses ask; the Unite team books a U meet session. */
export default function ExpertSessions() {
  const [status, setStatus] = useState('requested');
  const q = useQuery<Session[]>('/admin/expert-sessions', { status });
  const [times, setTimes] = useState<Record<string, string>>({});
  const book = useMutation(async (s: Session) => { const r = await api.request<{ room: string }>('POST', `/admin/expert-sessions/${s.id}/schedule`, { startsAt: new Date(times[s.id] ?? local(s.preferred[0])).toISOString(), minutes: 30 }); q.reload(); return r; });
  const close = useMutation(async (id: string, st: 'done' | 'cancelled') => { await api.request('POST', `/admin/expert-sessions/${id}/close`, { status: st }); q.reload(); return true; });
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Expert sessions" description="Businesses looking at a business deal ask for an online session with the Unite team. Choose a time (one of theirs, or another), and a U meet room is created for you and them; they are told by notification." />
      <Segmented label="Show" value={status} onChange={setStatus} options={[{ value: 'requested', label: 'Asked' }, { value: 'scheduled', label: 'Booked' }, { value: 'all', label: 'All' }]} />
      {(book.error || close.error) && <Alert tone="danger">{book.error || close.error}</Alert>}
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : !q.data.length ? <Card><EmptyState icon="calendar" title="Nothing here">No expert sessions in this list.</EmptyState></Card> : q.data.map((s) => (
        <Card key={s.id} title={`${s.organization} · ${s.reference}`} subtitle={s.deal} actions={<StatusBadge status={s.status} tone={TONE[s.status]} label={s.statusLabel} />}>
          <div className="cz-stack" style={{ gap: 8 }} data-expert-session={s.reference}>
            <p style={{ margin: 0 }}><strong>Wants advice on:</strong> {s.topic}</p>
            <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>{s.person} · {s.email} · asked {when(s.createdAt)}</p>
            {s.status === 'requested' ? (<>
              <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>Times that suit them: {s.preferred.map(when).join(' · ')}</p>
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap', alignItems: 'flex-end' }}>
                <TextInput type="datetime-local" label="Session time" value={times[s.id] ?? local(s.preferred[0])} onChange={(e) => setTimes({ ...times, [s.id]: e.target.value })} />
                <Button loading={book.pending} onClick={() => book.run(s)}>Book 30 minutes in U meet</Button>
                <Button variant="ghost" onClick={() => close.run(s.id, 'cancelled')}>Cancel</Button>
              </div>
            </>) : s.status === 'scheduled' ? (
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
                <span>Booked for <strong>{s.startsAt ? when(s.startsAt) : ''}</strong></span>
                {s.room && <a className="cz-btn cz-btn-secondary cz-btn-sm" href={webUrl(s.room)} target="_blank" rel="noopener noreferrer">Open U meet room</a>}
                <Button size="sm" onClick={() => close.run(s.id, 'done')}>Mark done</Button>
                <Button size="sm" variant="ghost" onClick={() => close.run(s.id, 'cancelled')}>Cancel</Button>
              </div>
            ) : null}
            <a href={webUrl(`/deals/${s.dealId}`)} target="_blank" rel="noopener noreferrer" style={{ fontSize: 13 }}>Open the deal dashboard</a>
          </div>
        </Card>
      ))}
    </div>
  );
}
