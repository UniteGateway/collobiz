'use client';
import { useState } from 'react';
import { Alert, Button, Card, Checkbox, EmptyState, LoadingState, Segmented, StatusBadge } from '@collabiz/ui';
import { BannerHeader } from '@/components/Banner';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Source { code: string; name: string; kind: string; url: string; homepage: string; enabled: boolean; autoPublish: boolean; approvalNote: string | null; approvedAt: string | null; lastRunAt: string | null; lastStatus: string | null; lastError: string | null; lastFound: number | null; counts: Record<string, number> }
interface Run { id: string; sourceCode: string; trigger: string; status: string; found: number; added: number; updated: number; expired: number; error: string | null; startedAt: string }
interface Item { id: string; kind: string; title: string; organisation: string | null; refNo: string | null; url: string; publishedOn: string | null; closesOn: string | null; sector: string | null; state: string | null; goals: string[]; source: string; foundOn: string; status: string }
const when = (d: string | null) => (d ? new Date(d).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }) : 'never');

/** Opportunity feed: the official sources read every morning, and the queue of items to approve before members see them. */
export default function WebFeed() {
  const o = useQuery<{ sources: Source[]; runs: Run[] }>('/admin/web-feed');
  const [status, setStatus] = useState('pending');
  const [source, setSource] = useState('');
  const items = useQuery<Item[]>(`/admin/web-feed/items?status=${status}${source ? `&source=${source}` : ''}`);
  const [sel, setSel] = useState<string[]>([]);
  const act = useMutation(async (fn: () => Promise<unknown>) => { const r = await fn(); o.reload(); items.reload(); setSel([]); return r; });
  const review = (decision: 'approve' | 'reject', ids = sel) => act.run(() => api.post('/admin/web-feed/items/review', { ids, decision }));
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Opportunity feed" description="Public tenders and schemes read every morning (after 06:30 IST) from approved official sources. Approve what members should see — each item always shows its source and links to the official page." />
      {act.error && <Alert tone="danger">{act.error}</Alert>}
      {o.error ? <ApiErrorView error={o.error} onRetry={o.reload} /> : !o.data ? <LoadingState /> : (
        <Card title="Sources" flush>
          <div className="vai-scroll"><table className="vai-table">
            <thead><tr><th>Source</th><th>Last run</th><th>Items</th><th>Read daily</th><th>Publish without review</th><th /></tr></thead>
            <tbody>{o.data.sources.map((s) => (
              <tr key={s.code} data-source={s.code}>
                <td><strong>{s.name}</strong><br /><a href={s.url} target="_blank" rel="noopener noreferrer" style={{ fontSize: 12.5 }}>{s.url}</a>{s.approvalNote && <><br /><span className="cz-muted" style={{ fontSize: 12 }}>Approved: {s.approvalNote}</span></>}</td>
                <td>{when(s.lastRunAt)}<br />{s.lastStatus && <StatusBadge status={s.lastStatus} tone={s.lastStatus === 'ok' ? 'success' : 'danger'} />}{s.lastError && <div className="cz-muted" style={{ fontSize: 12, maxWidth: 260 }}>{s.lastError}</div>}</td>
                <td style={{ fontSize: 13 }}>{Object.entries(s.counts).map(([k, n]) => `${k}: ${n}`).join(' · ') || '—'}</td>
                <td><Checkbox label={s.enabled ? 'On' : 'Off'} checked={s.enabled} onChange={(e) => { const on = e.target.checked; const note = on && !s.approvalNote ? prompt('Who approved reading this source, and do its terms allow it?') : s.approvalNote; if (on && !note) return; void act.run(() => api.request('PATCH', `/admin/web-feed/sources/${s.code}`, { enabled: on, ...(on ? { approvalNote: note } : {}) })); }} /></td>
                <td><Checkbox label={s.autoPublish ? 'Yes' : 'No — review first'} checked={s.autoPublish} onChange={(e) => void act.run(() => api.request('PATCH', `/admin/web-feed/sources/${s.code}`, { autoPublish: e.target.checked }))} /></td>
                <td><Button size="sm" variant="secondary" disabled={!s.enabled} loading={act.pending} onClick={() => void act.run(() => api.post(`/admin/web-feed/sources/${s.code}/run`))}>Run now</Button></td>
              </tr>
            ))}</tbody>
          </table></div>
        </Card>
      )}
      <Card title="Items">
        <div className="cz-row" style={{ gap: 12, flexWrap: 'wrap', alignItems: 'end', marginBottom: 12 }}>
          <Segmented label="Status" value={status} onChange={(v) => { setStatus(v); setSel([]); }} options={['pending', 'approved', 'rejected', 'expired'].map((v) => ({ value: v, label: v[0].toUpperCase() + v.slice(1) }))} />
          <label className="cz-field"><span className="cz-label">Source</span><select className="cz-select" value={source} onChange={(e) => setSource(e.target.value)}><option value="">All sources</option>{o.data?.sources.map((s) => <option key={s.code} value={s.code}>{s.name}</option>)}</select></label>
          {status === 'pending' && <><Button disabled={!sel.length} onClick={() => void review('approve')}>Approve selected ({sel.length})</Button><Button variant="secondary" disabled={!sel.length} onClick={() => void review('reject')}>Reject selected</Button></>}
        </div>
        {items.error ? <ApiErrorView error={items.error} onRetry={items.reload} /> : !items.data ? <LoadingState /> : !items.data.length ? <EmptyState icon="verify" title={`No ${status} items`} /> : (
          <div className="vai-scroll"><table className="vai-table">
            <thead><tr>{status === 'pending' && <th><input type="checkbox" aria-label="Select all" checked={sel.length === items.data.length} onChange={(e) => setSel(e.target.checked ? items.data!.map((i) => i.id) : [])} /></th>}<th>Item</th><th>Closes</th><th>Sorted as</th><th /></tr></thead>
            <tbody>{items.data.map((i) => (
              <tr key={i.id} data-item={i.id}>
                {status === 'pending' && <td><input type="checkbox" aria-label={`Select ${i.title}`} checked={sel.includes(i.id)} onChange={(e) => setSel(e.target.checked ? [...sel, i.id] : sel.filter((x) => x !== i.id))} /></td>}
                <td><a href={i.url} target="_blank" rel="noopener noreferrer"><strong>{i.title}</strong></a><br /><span className="cz-muted" style={{ fontSize: 12.5 }}>{[i.source, i.organisation, i.refNo, `found ${i.foundOn}`].filter(Boolean).join(' · ')}</span></td>
                <td>{i.closesOn ?? '—'}</td>
                <td style={{ fontSize: 12.5 }}>{[i.sector, i.state, i.goals.join(', ')].filter(Boolean).join(' · ')}</td>
                <td>{status === 'pending' ? <span className="cz-row" style={{ gap: 6 }}><Button size="sm" onClick={() => void review('approve', [i.id])}>Approve</Button><Button size="sm" variant="secondary" onClick={() => void review('reject', [i.id])}>Reject</Button></span> : <StatusBadge status={i.status} />}</td>
              </tr>
            ))}</tbody>
          </table></div>
        )}
      </Card>
      {o.data && <Card title="Recent runs">
        <ul style={{ margin: 0, fontSize: 13 }}>{o.data.runs.slice(0, 10).map((r) => <li key={r.id}>{when(r.startedAt)} · {r.sourceCode} · {r.trigger} · <strong>{r.status}</strong> · found {r.found}, new {r.added}, changed {r.updated}, expired {r.expired}{r.error ? ` — ${r.error}` : ''}</li>)}</ul>
      </Card>}
    </div>
  );
}

