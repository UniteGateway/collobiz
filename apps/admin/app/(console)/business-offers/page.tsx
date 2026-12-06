'use client';
import { useState } from 'react';
import { BannerHeader } from '@/components/Banner';
import { OFFER_CATEGORIES, SECTORS } from '@collabiz/types';
import { Alert, Button, Card, Checkbox, EmptyState, LoadingState, Segmented, Select, StatusBadge, TextArea, TextInput } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { webUrl } from '@/components/Workspace';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Offer { source?: string; sourceUrl?: string | null; sourceName?: string | null; id: string; code: string; title: string; summary: string; categoryLabel: string; side: string; status: string; statusLabel: string; publisher: string; publisherKyb: string; city: string | null; region: string | null; expiresOn: string; regulated: boolean; upfrontRequired: boolean; checks: string[]; uniteFirst: { consent?: boolean; open: boolean; until?: string } | null }
const AGENT_CHECKS: [string, string][] = [['source_checked', 'I opened the source page and the deal is there'], ['duplicate_check_done', 'Checked for duplicate listings'], ['category_permitted', 'Category is permitted on COLLABIZ']];
const CHECKS: [string, string][] = [
  ['publisher_kyb_verified', 'Publisher’s business verification (KYB) is complete'], ['authority_to_offer_confirmed', 'Publisher confirmed authority to make this offer'],
  ['documents_reviewed', 'Supporting documents were reviewed'], ['duplicate_check_done', 'Checked for duplicate listings'], ['category_permitted', 'Category is permitted on COLLABIZ'],
];

/** Business offer checks — COLLABIZ moderators approve, reject, suspend or reinstate partner offers, recording the checks done. */
export default function BusinessOfferChecks() {
  const [status, setStatus] = useState('pending_verification');
  const q = useQuery<Offer[]>(`/admin/business-offers?status=${status}`);
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Business deals" description="Deals go live only after these checks: members’ offers and drafts from the deal agent alike. Record only the checks you actually did — they are shown to everyone who views the deal." />
      <AddDeal onDone={() => setStatus('active')} />
      <Segmented label="Show" value={status} onChange={setStatus} options={[{ value: 'pending_verification', label: 'Waiting for checks' }, { value: 'active', label: 'Live' }, { value: 'suspended', label: 'Suspended' }, { value: 'all', label: 'All' }]} />
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : !q.data.length ? <Card><EmptyState icon="verify" title="Nothing here">No offers in this state.</EmptyState></Card> : (
        q.data.map((o) => <Review key={o.id} o={o} onDone={q.reload} />)
      )}
    </div>
  );
}

/** Manual entry by the Unite team: a person enters the deal for a Unite Group company, so it is live at once. */
function AddDeal({ onDone }: { onDone: () => void }) {
  const [open, setOpen] = useState(false);
  const cos = useQuery<{ companies: { id: string; name: string }[] }>(open ? '/admin/deal-sources' : null);
  const [f, setF] = useState({ ownerOrgId: '', title: '', summary: '', category: 'franchise', side: 'offering', sector: 'solar', city: '', region: '', expiresOn: new Date(Date.now() + 60 * 86400000).toISOString().slice(0, 10) });
  const set = (k: keyof typeof f) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value });
  const add = useMutation(async () => { const d = await api.request<{ code: string }>('POST', '/admin/business-deals', { ...f, city: f.city || undefined, region: f.region || undefined }, { idempotent: true }); setOpen(false); onDone(); return d; });
  if (!open) return <div className="cz-row" style={{ gap: 10, alignItems: 'center' }}><Button onClick={() => setOpen(true)}>Add a deal</Button>{add.data && <span className="cz-muted">Added {add.data.code}. It is live.</span>}</div>;
  return (
    <Card title="Add a deal (Unite team)" subtitle="Entered by a person for a Unite Group company, so it goes live at once, marked “Added by the Unite team”.">
      <form data-form="unite-deal" className="cz-stack" style={{ gap: 8 }} onSubmit={(e) => { e.preventDefault(); add.run(); }} noValidate>
        {add.error && <Alert tone="danger">{add.error}</Alert>}
        <Select label="Deal owner (Unite Group company)" value={f.ownerOrgId} onChange={set('ownerOrgId')} placeholder="Choose" options={(cos.data?.companies ?? []).map((c) => ({ value: c.id, label: c.name }))} error={add.fieldErrors.ownerOrgId} />
        <TextInput label="Title" value={f.title} onChange={set('title')} error={add.fieldErrors.title} />
        <TextArea label="What the deal is" rows={3} value={f.summary} onChange={set('summary')} error={add.fieldErrors.summary} />
        <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
          <Select label="Type" value={f.category} onChange={set('category')} options={OFFER_CATEGORIES.map((c) => ({ value: c.code, label: c.label }))} />
          <Select label="Offering or seeking" value={f.side} onChange={set('side')} options={[{ value: 'offering', label: 'Offering' }, { value: 'seeking', label: 'Seeking a partner' }]} />
          <Select label="Sector" value={f.sector} onChange={set('sector')} options={SECTORS.map((x) => ({ value: x.code, label: x.name }))} />
        </div>
        <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
          <TextInput label="City (optional)" value={f.city} onChange={set('city')} />
          <TextInput label="State or region (optional)" value={f.region} onChange={set('region')} />
          <TextInput label="Open until" type="date" value={f.expiresOn} onChange={set('expiresOn')} error={add.fieldErrors.expiresOn} />
        </div>
        <div className="cz-row" style={{ gap: 8 }}><Button type="submit" loading={add.pending} disabled={!f.ownerOrgId}>Publish deal</Button><Button variant="ghost" onClick={() => setOpen(false)}>Cancel</Button></div>
      </form>
    </Card>
  );
}

function Review({ o, onDone }: { o: Offer; onDone: () => void }) {
  const [checks, setChecks] = useState<string[]>([]);
  const [note, setNote] = useState('');
  const act = useMutation(async (decision: string) => { await api.request('POST', `/admin/business-offers/${o.id}/moderate`, { decision, checks, note: note || undefined }, { idempotent: true }); onDone(); return true; });
  return (
    <Card title={o.title} subtitle={`${o.code} · ${o.categoryLabel} · ${o.side === 'offering' ? 'Offering' : 'Seeking'} · ${o.publisher}${o.city ? `, ${o.city}` : ''}`}
      actions={<StatusBadge status={o.status} label={o.statusLabel} tone={o.status === 'active' ? 'success' : o.status === 'suspended' ? 'danger' : 'warning'} />}>
      <div data-review={o.code} className="cz-stack" style={{ gap: 8 }}>
        <p style={{ margin: 0, whiteSpace: 'pre-wrap' }}>{o.summary}</p>
        <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>Publisher KYB: <strong>{o.publisherKyb}</strong> · Expires {o.expiresOn} · {o.upfrontRequired ? 'Upfront payment required' : 'No upfront payment'}{o.regulated ? ' · Regulated category: discovery only' : ''}</p>
        {o.uniteFirst?.consent && o.status === 'pending_verification' && <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>Publisher asked for a Unite first look: on approval the matching Unite company sees it alone for 48 hours, then it is listed for everyone.</p>}
        {o.uniteFirst?.open && <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>In Unite first look until {new Date(o.uniteFirst.until ?? '').toLocaleString('en-IN')}.</p>}
        <p style={{ margin: 0, fontSize: 13 }}><a href={webUrl(`/deals/${o.id}`)} target="_blank" rel="noopener noreferrer" data-deal-dashboard-link>Deal dashboard</a> · <a href={webUrl(`/deals/${o.id}/edit`)} target="_blank" rel="noopener noreferrer">Fill the dashboard (return, protections, market study, documents)</a></p>
        {act.error && <Alert tone="danger">{act.error}</Alert>}
        {o.source === 'agent' && <p style={{ margin: 0, fontSize: 13 }} data-agent-source>Found by the deal agent on <strong>{o.sourceName ?? 'a public page'}</strong>: <a href={o.sourceUrl ?? '#'} target="_blank" rel="noopener noreferrer">open the source</a>. Confirm the deal there before approving.</p>}
        {o.status === 'pending_verification' && (
          <fieldset style={{ border: 0, padding: 0, margin: 0 }}><legend className="cz-muted" style={{ fontSize: 13, marginBottom: 4 }}>Checks you completed</legend>
            {(o.source === 'agent' ? AGENT_CHECKS : CHECKS).map(([k, l]) => <Checkbox key={k} label={l} checked={checks.includes(k)} onChange={(e) => setChecks(e.target.checked ? [...checks, k] : checks.filter((x) => x !== k))} />)}
          </fieldset>
        )}
        {o.status !== 'pending_verification' && o.checks.length > 0 && <ul style={{ margin: 0, paddingLeft: 18, fontSize: 13 }}>{o.checks.map((c) => <li key={c}>{c}</li>)}</ul>}
        <TextArea label="Note to the publisher (required to reject or suspend)" rows={2} value={note} onChange={(e) => setNote(e.target.value)} />
        <div className="cz-row" style={{ gap: 8 }}>
          {o.status === 'pending_verification' && <><Button size="sm" loading={act.pending} disabled={!checks.includes(o.source === 'agent' ? 'source_checked' : 'publisher_kyb_verified')} onClick={() => act.run('approve')}>Approve and publish</Button><Button size="sm" variant="ghost" disabled={note.length < 5} onClick={() => act.run('reject')}>Reject</Button></>}
          {['active', 'negotiating'].includes(o.status) && <Button size="sm" variant="danger" disabled={note.length < 5} onClick={() => act.run('suspend')}>Suspend</Button>}
          {o.status === 'suspended' && <Button size="sm" onClick={() => act.run('reinstate')}>Reinstate</Button>}
        </div>
      </div>
    </Card>
  );
}
