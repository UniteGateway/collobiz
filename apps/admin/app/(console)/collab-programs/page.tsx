'use client';
import { Fragment, useState } from 'react';
import { CA_STATUS_LABELS, FINDER_BUSINESS_TYPES, FINDER_GOALS, FINDER_RESOURCES, PROGRAM_STATUSES, PROGRAM_STATUS_LABELS, type CaStatus } from '@collabiz/types';
import { Alert, Button, Card, Checkbox, ChipSelect, EmptyState, LoadingState, Segmented, Select, StatusBadge, TextArea, TextInput } from '@collabiz/ui';
import { BannerHeader } from '@/components/Banner';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface P {
  code: string; title: string; company: string; summary: string; kind: string; model: string; category: string; coverage: string; states: string[]; benefits: string[]; eligibility: string; terms: string | null;
  action: string; href: string; photo: string; image: string | null; status: string; statusLabel: string; statusNote: string | null; published: boolean; capacity: number | null; documents: string[];
  businessTypes: string[]; goals: string[]; resources: string[]; requiresCodes: string[]; requiresVerified: boolean; weights: { type: number; goal: number; resource: number; location: number };
  managerOrgId: string | null; watchers: number; applications: Record<string, number>; updatedAt: string;
}
interface A { applicantTrust?: { score: number; bandLabel: string; confidence: string } | null; id: string; code: string; status: string; statusLabel: string; program: { code: string; title: string; company: string }; answers: Record<string, string | number>; profile: Record<string, string | null>; requestNote: string | null; submittedAt: string | null; managerMoves: string[] }
interface Analytics { totals: { intents: number; orgs: number; runs: number; apps: number; saved: number }; businessTypes: { code: string; label: string; n: number }[]; goals: { code: string; label: string; n: number }[]; byProgram: { code: string; title: string; statusLabel: string; n: number }[] }

const NOTE_REQUIRED = ['documents_required', 'ineligible', 'rejected', 'approved', 'commercial_review'];

/** Collab programmes: what the Smart Collab Finder shows, who may apply, and the applications waiting for review. */
export default function CollabPrograms() {
  const q = useQuery<P[]>('/admin/collab/programs');
  const [tab, setTab] = useState('programs');
  const [open, setOpen] = useState<string | null>(null);
  const apps = useQuery<A[]>(tab === 'apps' ? '/admin/collab/applications' : null);
  const an = useQuery<Analytics>(tab === 'analytics' ? '/admin/collab/analytics' : null);
  const waiting = (q.data ?? []).reduce((s, p) => s + (p.applications.submitted ?? 0) + (p.applications.under_review ?? 0), 0);
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Collab programmes" description="Programmes and tools shown in the Smart Collab Finder. A programme takes applications only when it is open — opening one records who approved it. Applications are reviewed here; nothing is approved automatically." />
      <Segmented label="Show" value={tab} onChange={setTab} options={[{ value: 'programs', label: `Programmes (${q.data?.length ?? '…'})` }, { value: 'apps', label: `Applications (${waiting} waiting)` }, { value: 'new', label: 'Register a programme' }, { value: 'analytics', label: 'Analytics' }]} />
      {tab === 'programs' && (q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : (
        <Card flush>
          <div className="vai-scroll"><table className="vai-table">
            <thead><tr><th>Programme</th><th>Kind</th><th>Status</th><th>Published</th><th>Applications</th><th>Watching</th><th /></tr></thead>
            <tbody>{q.data.map((p) => (
              <tr key={p.code} data-program={p.code}>
                <td><strong>{p.title}</strong><br /><span className="cz-muted" style={{ fontSize: 12.5 }}>{p.company} · {p.code}</span></td>
                <td>{p.kind === 'module' ? 'COLLABIZ tool' : 'Programme'}</td>
                <td><StatusBadge status={p.status} label={p.statusLabel} tone={p.status === 'open' ? 'success' : p.status === 'closed' ? 'neutral' : 'warning'} /></td>
                <td>{p.published ? 'Yes' : 'No'}</td>
                <td>{Object.entries(p.applications).map(([s, n]) => `${CA_STATUS_LABELS[s as CaStatus] ?? s}: ${n}`).join(' · ') || '—'}</td>
                <td>{p.watchers}</td>
                <td><Button size="sm" variant="secondary" onClick={() => setOpen(open === p.code ? null : p.code)}>{open === p.code ? 'Close' : 'Edit'}</Button></td>
              </tr>
            ))}</tbody>
          </table></div>
          {open && q.data.find((p) => p.code === open) && <div style={{ padding: 16 }}><Editor p={q.data.find((p) => p.code === open)!} onSaved={() => q.reload()} /></div>}
        </Card>
      ))}
      {tab === 'apps' && (apps.error ? <ApiErrorView error={apps.error} onRetry={apps.reload} /> : !apps.data ? <LoadingState /> : !apps.data.length
        ? <Card><EmptyState icon="verify" title="No applications yet" /></Card>
        : apps.data.map((a) => <AppCard key={a.id} a={a} onDone={() => { apps.reload(); q.reload(); }} />))}
      {tab === 'new' && <Create onDone={() => { setTab('programs'); q.reload(); }} />}
      {tab === 'analytics' && (an.error ? <ApiErrorView error={an.error} onRetry={an.reload} /> : !an.data ? <LoadingState /> : (
        <div className="cz-stack">
          <p className="cz-muted" style={{ margin: 0 }}>{an.data.totals.intents} saved selections from {an.data.totals.orgs} businesses · {an.data.totals.runs} saved searches run · {an.data.totals.apps} applications · {an.data.totals.saved} searches with alerts</p>
          <div className="cz-grid" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', display: 'grid', gap: 12 }}>
            <Card title="What members do">{an.data.businessTypes.length ? <ul>{an.data.businessTypes.map((x) => <li key={x.code}>{x.label}: {x.n}</li>)}</ul> : <p className="cz-muted">No data yet.</p>}</Card>
            <Card title="Why they collaborate">{an.data.goals.length ? <ul>{an.data.goals.map((x) => <li key={x.code}>{x.label}: {x.n}</li>)}</ul> : <p className="cz-muted">No data yet.</p>}</Card>
            <Card title="Applications by programme">{an.data.byProgram.length ? <ul>{an.data.byProgram.map((x) => <li key={x.code + x.statusLabel}>{x.title} — {x.statusLabel}: {x.n}</li>)}</ul> : <p className="cz-muted">No applications yet.</p>}</Card>
          </div>
        </div>
      ))}
    </div>
  );
}

const lines = (s: string) => s.split('\n').map((x) => x.trim()).filter(Boolean);
function Editor({ p, onSaved }: { p: P; onSaved: () => void }) {
  const [f, setF] = useState({ ...p, benefitsText: p.benefits.join('\n'), docsText: p.documents.join('\n'), statesText: p.states.join(', '), statusNote: '' });
  const save = useMutation(async () => {
    const body = {
      title: f.title, company: f.company, summary: f.summary, model: f.model, category: f.category, coverage: f.coverage, eligibility: f.eligibility, terms: f.terms || null, action: f.action, href: f.href,
      benefits: lines(f.benefitsText).slice(0, 6), documents: lines(f.docsText), states: f.statesText.split(/[,\s]+/).map((x) => x.trim().toUpperCase()).filter(Boolean),
      businessTypes: f.businessTypes, goals: f.goals, resources: f.resources, requires: f.requiresCodes, requiresVerified: f.requiresVerified, published: f.published, capacity: f.capacity || null, weights: f.weights,
      ...(f.status !== p.status ? { status: f.status, statusNote: f.statusNote || null } : {}),
    };
    await api.request('PATCH', `/admin/collab/programs/${p.code}`, body); onSaved(); return true;
  });
  const upload = useMutation(async (file: File) => { const fd = new FormData(); fd.append('file', file); await api.request('POST', `/admin/collab/programs/${p.code}/image`, undefined, { form: fd }); onSaved(); return true; });
  const opts = (l: readonly { code: string; label: string }[]) => l.map((x) => ({ value: x.code, label: x.label }));
  return (
    <form className="cz-stack" aria-label={`Edit ${p.title}`} onSubmit={(e) => { e.preventDefault(); void save.run(); }}>
      <div className="cz-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 12 }}>
        <TextInput label="Title" value={f.title} onChange={(e) => setF({ ...f, title: e.target.value })} />
        <TextInput label="Company" value={f.company} onChange={(e) => setF({ ...f, company: e.target.value })} />
        <TextInput label="Business model" value={f.model} onChange={(e) => setF({ ...f, model: e.target.value })} />
        <TextInput label="Category" value={f.category} onChange={(e) => setF({ ...f, category: e.target.value })} />
        <TextInput label="Coverage" value={f.coverage} onChange={(e) => setF({ ...f, coverage: e.target.value })} />
        <TextInput label="States (codes, empty = all India)" value={f.statesText} onChange={(e) => setF({ ...f, statesText: e.target.value })} />
        <TextInput label="Button label" value={f.action} onChange={(e) => setF({ ...f, action: e.target.value })} />
        <TextInput label="Details page (in-app path)" value={f.href} onChange={(e) => setF({ ...f, href: e.target.value })} />
        <TextInput label="Capacity (approved places)" type="number" value={f.capacity ?? ''} onChange={(e) => setF({ ...f, capacity: e.target.value ? Number(e.target.value) : null })} />
      </div>
      <TextArea label="Summary" rows={2} value={f.summary} onChange={(e) => setF({ ...f, summary: e.target.value })} />
      <TextInput label="Eligibility" value={f.eligibility} onChange={(e) => setF({ ...f, eligibility: e.target.value })} />
      <TextArea label="Approved commercial terms summary (leave empty until approved)" rows={2} value={f.terms ?? ''} onChange={(e) => setF({ ...f, terms: e.target.value })} />
      <div className="cz-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 12 }}>
        <TextArea label="Benefits (one per line, up to 6)" rows={3} value={f.benefitsText} onChange={(e) => setF({ ...f, benefitsText: e.target.value })} />
        <TextArea label="Documents required (one per line)" rows={3} value={f.docsText} onChange={(e) => setF({ ...f, docsText: e.target.value })} />
      </div>
      <ChipSelect legend="Business types it serves" options={opts(FINDER_BUSINESS_TYPES)} value={f.businessTypes} onChange={(v) => setF({ ...f, businessTypes: v })} />
      <ChipSelect legend="Goals it serves" options={opts(FINDER_GOALS)} value={f.goals} onChange={(v) => setF({ ...f, goals: v })} />
      <ChipSelect legend="Resources it uses" options={opts(FINDER_RESOURCES)} value={f.resources} onChange={(v) => setF({ ...f, resources: v })} />
      <ChipSelect legend="Must have at least one of (eligibility)" options={opts(FINDER_RESOURCES)} value={f.requiresCodes} onChange={(v) => setF({ ...f, requiresCodes: v })} />
      <fieldset style={{ border: 0, padding: 0, margin: 0 }}><legend style={{ fontWeight: 600, marginBottom: 6 }}>Matching weights (fit points)</legend>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, minmax(0, 1fr))', gap: 8 }}>
          {(['type', 'goal', 'resource', 'location'] as const).map((k) => <TextInput key={k} label={k[0].toUpperCase() + k.slice(1)} type="number" min={0} max={60} value={f.weights[k]} onChange={(e) => setF({ ...f, weights: { ...f.weights, [k]: Number(e.target.value) } })} />)}
        </div>
      </fieldset>
      <div className="cz-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 12, alignItems: 'end' }}>
        <Select label="Status" value={f.status} onChange={(e) => setF({ ...f, status: e.target.value })} options={PROGRAM_STATUSES.map((s) => ({ value: s, label: PROGRAM_STATUS_LABELS[s] }))} />
        {f.status !== p.status && <TextInput label={f.status === 'open' ? 'Who approved opening it (name, reference)' : 'Note'} value={f.statusNote} onChange={(e) => setF({ ...f, statusNote: e.target.value })} />}
        <Checkbox label="Published in the finder" checked={f.published} onChange={(e) => setF({ ...f, published: e.target.checked })} />
        <Checkbox label="Verified businesses only" checked={f.requiresVerified} onChange={(e) => setF({ ...f, requiresVerified: e.target.checked })} />
      </div>
      <label style={{ fontSize: 13.5 }}>Approved image (PNG, JPEG or WEBP){p.image ? ' — uploaded' : ` — using library photo “${p.photo}”`}<br />
        <input type="file" accept="image/png,image/jpeg,image/webp" onChange={(e) => { const x = e.target.files?.[0]; if (x) void upload.run(x); }} /></label>
      {(save.error || upload.error) && <Alert tone="danger">{save.error ?? upload.error}</Alert>}
      {save.data && <Alert tone="success">Saved.</Alert>}
      <div><Button type="submit" loading={save.pending}>Save programme</Button></div>
    </form>
  );
}

function AppCard({ a, onDone }: { a: A; onDone: () => void }) {
  const [to, setTo] = useState(a.managerMoves[0] ?? '');
  const [note, setNote] = useState('');
  const move = useMutation(async () => { await api.post(`/admin/collab/applications/${a.id}/status`, { to, ...(note ? { note } : {}) }); onDone(); return true; });
  return (
    <Card title={`${a.code} — ${a.program.title}`} subtitle={`${a.profile.name ?? 'Applicant'} · ${a.profile.city ?? ''} · ${a.profile.verification ?? ''}${a.submittedAt ? ` · submitted ${new Date(a.submittedAt).toLocaleDateString('en-IN')}` : ''}`} actions={<span className="cz-row" style={{ gap: 8, alignItems: 'center' }}>{a.applicantTrust && <span title="Applicant's Trust Score, from records on COLLABIZ" data-trust={a.applicantTrust.score} style={{ fontWeight: 700, fontSize: 13 }}>Trust {a.applicantTrust.score}/100 · {a.applicantTrust.bandLabel}{a.applicantTrust.confidence === 'limited' ? ' (limited record)' : ''}</span>}<StatusBadge status={a.status} label={a.statusLabel} /></span>}>
      <div data-application={a.code} className="cz-stack" style={{ gap: 8 }}>
        <dl style={{ display: 'grid', gridTemplateColumns: 'max-content 1fr', gap: '4px 12px', margin: 0, fontSize: 13.5 }}>
          {[...Object.entries(a.profile), ...Object.entries(a.answers)].filter(([, v]) => v != null && v !== '').map(([k, v]) => <Fragment key={k}><dt className="cz-muted">{k}</dt><dd style={{ margin: 0 }}>{String(v)}</dd></Fragment>)}
        </dl>
        {a.requestNote && <p className="cz-muted" style={{ margin: 0 }}>Last request: {a.requestNote}</p>}
        {a.managerMoves.length > 0 && <div style={{ display: 'grid', gridTemplateColumns: 'minmax(160px, 220px) 1fr auto', gap: 8, alignItems: 'end' }}>
          <Select label="Move to" value={to} onChange={(e) => setTo(e.target.value)} options={a.managerMoves.map((m) => ({ value: m, label: CA_STATUS_LABELS[m as CaStatus] }))} />
          <TextInput label={to === 'approved' ? 'Who approved it and on what basis' : to === 'documents_required' ? 'Documents needed' : NOTE_REQUIRED.includes(to) ? 'Note (required)' : 'Note (optional)'} value={note} onChange={(e) => setNote(e.target.value)} />
          <Button loading={move.pending} onClick={() => void move.run()}>Update</Button>
        </div>}
        {move.error && <Alert tone="danger">{move.error}</Alert>}
      </div>
    </Card>
  );
}

function Create({ onDone }: { onDone: () => void }) {
  const [f, setF] = useState({ code: '', title: '', company: '', summary: '', model: '', category: '', coverage: 'All India', eligibility: '', action: 'Apply', href: '/collab' });
  const go = useMutation(async () => { await api.post('/admin/collab/programs', { ...f, kind: 'programme', published: false }); onDone(); return true; });
  return (
    <Card title="Register a collaboration programme" subtitle="It starts unpublished and coming soon. Set who it is for and publish it from the list; open it only with the company’s recorded approval.">
      <form className="cz-stack" onSubmit={(e) => { e.preventDefault(); void go.run(); }}>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 12 }}>
          {(['code', 'title', 'company', 'model', 'category', 'coverage', 'eligibility', 'action', 'href'] as const).map((k) => <TextInput key={k} label={{ code: 'Code (lower_case)', title: 'Title', company: 'Company', model: 'Business model', category: 'Category', coverage: 'Coverage', eligibility: 'Eligibility', action: 'Button label', href: 'Details page (in-app path)' }[k]} value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} />)}
        </div>
        <TextArea label="Summary" rows={2} value={f.summary} onChange={(e) => setF({ ...f, summary: e.target.value })} />
        {go.error && <Alert tone="danger">{go.error}</Alert>}
        <div><Button type="submit" loading={go.pending}>Register programme</Button></div>
      </form>
    </Card>
  );
}
