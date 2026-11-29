'use client';
import { useState } from 'react';
import { useParams } from 'next/navigation';
import Link from 'next/link';
import { Alert, Button, ButtonLink, DescriptionList, Skeleton, TextArea, Timeline } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';
import { CA_STATUS_LABELS } from '@collabiz/types';
const STATUS = CA_STATUS_LABELS as Record<string, string>;
import { photo } from '@/lib/photos';

interface AppView {
  id: string; code: string; status: string; statusLabel: string; program: { code: string; title: string; company: string; href: string; photo: string; documents: string[] };
  answers: Record<string, string | number>; profile: Record<string, string | null>; requestNote: string | null; submittedAt: string | null; createdAt: string;
  applicantMoves: string[]; managerMoves: string[]; history: { from: string | null; to: string; toLabel: string; by: string; note: string | null; at: string }[];
  next: { label: string; text: string; href: string } | null;
}
const PROFILE_LABELS: Record<string, string> = { name: 'Business', legalName: 'Legal name', city: 'City', verification: 'Verification', gstin: 'GSTIN', sectors: 'Sectors', regions: 'Regions', employees: 'Employees' };

/** One Collab programme application: status, what was shared, the history and the next step. */
export default function CollabApplication() {
  const { id } = useParams<{ id: string }>();
  const q = useQuery<AppView>(`/collab/applications/${id}`);
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const move = async (to: string) => {
    setBusy(true); setErr(null);
    try { q.setData(await api.post<AppView>(`/collab/applications/${id}/status`, { to, ...(note ? { note } : {}) })); setNote(''); }
    catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  const a = q.data;
  return (
    <Screen page={{ key: 'collab-application', title: a ? `${a.program.title} — ${a.code}` : 'Application', access: 'partner' }} eyebrow="Collab application"
      actions={<ButtonLink href="/collab" variant="secondary">Back to Collab</ButtonLink>}>
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !a ? <Skeleton height={360} /> : (
        <div className="cz-finder-app">
          <section className="cz-card cz-finder-app-head" aria-label="Status">
            <img src={photo(a.program.photo)} alt="" aria-hidden />
            <div>
              <h2 style={{ margin: 0 }}>{a.program.title}</h2>
              <p className="cz-muted" style={{ margin: '4px 0' }}>{a.program.company} · {a.code}{a.submittedAt ? ` · submitted ${new Date(a.submittedAt).toLocaleDateString('en-IN')}` : ''}</p>
              <span className="cz-finder-tag" data-tone={['approved', 'activated', 'eligible'].includes(a.status) ? 'green' : a.status === 'documents_required' ? 'amber' : ['rejected', 'ineligible', 'withdrawn'].includes(a.status) ? 'grey' : 'blue'} data-status>{a.statusLabel}</span>
            </div>
          </section>
          {a.status === 'documents_required' && <Alert tone="warning" title="Documents requested">{a.requestNote} Upload them to your <Link href="/vault">document vault</Link> and tell the programme team below.</Alert>}
          {a.next && <Alert tone="success" title={a.next.label}>{a.next.text} <Link href={a.next.href}>Open</Link></Alert>}
          <div className="cz-finder-app-grid">
            <section className="cz-card" aria-label="History"><h3 style={{ marginTop: 0 }}>History</h3>
              <Timeline items={a.history.map((h, i) => ({ id: String(i), at: new Date(h.at).toLocaleString('en-IN'), title: `${h.toLabel} — ${h.by === 'manager' ? a.program.company : 'you'}`, detail: h.note ?? undefined }))} />
            </section>
            <section className="cz-card" aria-label="What you shared"><h3 style={{ marginTop: 0 }}>What you shared</h3>
              <DescriptionList items={[...Object.entries(a.profile).filter(([, v]) => v).map(([k, v]) => [PROFILE_LABELS[k] ?? k, String(v)] as [string, string]), ...Object.entries(a.answers).filter(([, v]) => v !== '').map(([k, v]) => [k, String(v)] as [string, string])]} />
            </section>
          </div>
          {a.managerMoves.length > 0 && <ManagerPanel a={a} onDone={(v) => q.setData(v)} />}
          {a.applicantMoves.length > 0 && !a.managerMoves.length && (
            <section className="cz-card cz-stack" aria-label="Your actions">
              {a.applicantMoves.includes('under_review') && <TextArea label="Message to the programme team" rows={2} value={note} onChange={(e) => setNote(e.target.value)} placeholder="Which documents you sent and where" />}
              {err && <Alert tone="danger">{err}</Alert>}
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
                {a.applicantMoves.includes('submitted') && <Button loading={busy} onClick={() => void move('submitted')}>Submit application</Button>}
                {a.applicantMoves.includes('under_review') && <Button loading={busy} disabled={note.trim().length < 5} onClick={() => void move('under_review')}>I’ve sent the documents</Button>}
                {a.applicantMoves.includes('withdrawn') && <Button variant="secondary" loading={busy} onClick={() => { if (confirm('Withdraw this application?')) void move('withdrawn'); }}>Withdraw</Button>}
              </div>
            </section>
          )}
        </div>
      )}
    </Screen>
  );
}

/** Shown to the programme manager (Unite staff or the programme's company admins): move the application on, with a note. */
function ManagerPanel({ a, onDone }: { a: AppView; onDone: (v: AppView) => void }) {
  const [to, setTo] = useState(a.managerMoves[0]);
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const go = async () => {
    setBusy(true); setErr(null);
    try { onDone(await api.post<AppView>(`/admin/collab/applications/${a.id}/status`, { to, ...(note ? { note } : {}) })); setNote(''); }
    catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  return (
    <section className="cz-card cz-stack" aria-label="Programme manager review">
      <h3 style={{ margin: 0 }}>Review as programme manager</h3>
      <div className="cz-row" style={{ gap: 10, flexWrap: 'wrap', alignItems: 'end' }}>
        <label className="cz-field" style={{ minWidth: 200 }}><span className="cz-label">Move to</span>
          <select className="cz-select" value={to} onChange={(e) => setTo(e.target.value)}>{a.managerMoves.map((m) => <option key={m} value={m}>{STATUS[m] ?? m}</option>)}</select></label>
        <div style={{ flex: 1, minWidth: 240 }}><TextArea label={to === 'approved' ? 'Who approved it and on what basis' : to === 'documents_required' ? 'Documents needed' : 'Note'} rows={2} value={note} onChange={(e) => setNote(e.target.value)} /></div>
        <Button loading={busy} onClick={() => void go()}>Update</Button>
      </div>
      {err && <Alert tone="danger">{err}</Alert>}
      <p className="cz-muted" style={{ margin: 0, fontSize: 12.5 }}>Approval is recorded with your note; the agreement is then prepared in Contracts. Nothing is approved automatically.</p>
    </section>
  );
}
