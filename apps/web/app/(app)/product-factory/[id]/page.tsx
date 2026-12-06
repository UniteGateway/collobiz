'use client';
import { useParams } from 'next/navigation';
import { useState } from 'react';
import { Alert, Button, Card, Select, Skeleton, TextArea } from '@collabiz/ui';
import { PF_INTEREST_ROLES, PF_STATUS, type PfEvidence, type PfInterestRole, type PfScore, type PfSizing } from '@collabiz/types';
import { Screen, ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';
import type { PfCard } from '../page';

interface Detail extends PfCard {
  staff: boolean; productDetail: { description: string; loadKw: number | null; hoursPerDay: number | null; loadSource: string | null };
  marketDetail: { region: string | null; peakSunHours: number | null; sunSource: string | null };
  scoreDetail: PfScore; evidence: PfEvidence[]; sizing: PfSizing | null; aiDraft: string | null; aiProvider: string | null; aiModel: string | null; aiAt: string | null; statusNote: string | null;
  interestsByRole: Record<string, number>; mine: { id: string; role: PfInterestRole; note: string | null }[]; interestList: { id: string; org: string; role: PfInterestRole; note: string | null; createdAt: string }[] | null;
}
const day = (d: string | null) => (d ? new Date(d).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : 'date not given');

export default function ProductIdea() {
  const { id } = useParams<{ id: string }>();
  const r = useQuery<Detail>(`/product-factory/ideas/${id}`);
  const [role, setRole] = useState<PfInterestRole>('manufacturer'); const [note, setNote] = useState(''); const [done, setDone] = useState<string | null>(null);
  const join = useMutation(async () => { await api.post(`/product-factory/ideas/${id}/interest`, { role, note: note || undefined }); setDone(`Registered as ${PF_INTEREST_ROLES[role].toLowerCase()}. Unite will contact you when partners are being formed.`); setNote(''); r.reload(); });
  const d = r.data;
  return (
    <Screen page={{ key: 'product-factory-idea', title: d?.title ?? 'Product idea', access: 'partner' }} eyebrow={d ? `Product Factory · ${d.code}` : 'Product Factory'} description={d?.pitch}>
      {r.error ? <ApiErrorView error={r.error} onRetry={r.reload} /> : !d ? <Skeleton height={320} /> : <>
        {d.staff && <Alert tone="info" title={`Unite staff view · ${PF_STATUS[d.status]}`}>{d.statusNote ?? 'Shortlist, publish, draft or send to Venture AI from the admin console → Product Factory.'}</Alert>}
        <div className="cz-grid cz-grid-2" style={{ alignItems: 'start', marginTop: 12 }}>
          <div className="cz-stack">
            <Card title="The combination">
              <dl className="cz-dl">
                <dt>Product</dt><dd>{d.product} <span className="cz-muted">({d.category})</span><br /><span className="cz-muted">{d.productDetail.description}</span></dd>
                <dt>Energy</dt><dd>{d.energyLabel}</dd>
                <dt>Market</dt><dd>{d.market}{d.marketDetail.region ? ` · ${d.marketDetail.region}` : ''}</dd>
              </dl>
            </Card>
            <Card title="Demand score" subtitle="Ranks demand signals — not a sales forecast">
              <p style={{ fontSize: 28, margin: '0 0 6px' }}><strong>{d.scoreDetail.score}</strong><span className="cz-muted" style={{ fontSize: 15 }}>/100 · {d.scoreDetail.label}</span></p>
              <ul className="cz-hbars">{([['Matching notices and pools', d.scoreDetail.parts.demand, 50], ['Recent (last 30 days)', d.scoreDetail.parts.recency, 20], ['Pooled by members', d.scoreDetail.parts.pooled, 15], ['Energy fit and sizing', d.scoreDetail.parts.fit, 15]] as const).map(([l, v, max]) =>
                <li key={l}><span>{l}</span><i style={{ width: `${(v / max) * 100}%` }} /><strong style={{ minWidth: 46 }}>{v}/{max}</strong></li>)}</ul>
              {d.scoreDetail.notes.map((n) => <p key={n} className="cz-muted" style={{ fontSize: 13, margin: '6px 0 0' }}>{n}</p>)}
            </Card>
            <Card title="Solar sizing (estimate, per unit)">
              {d.sizing ? <>
                <div className="cz-ugp-result">
                  <div><span>Energy a day</span><strong>{d.sizing.dailyKwh} kWh</strong></div>
                  <div><span>Solar</span><strong>{d.sizing.pvKwp} kWp</strong></div>
                  {d.sizing.batteryKwh != null && <div><span>Battery</span><strong>{d.sizing.batteryKwh} kWh</strong></div>}
                </div>
                <ul className="cz-muted" style={{ fontSize: 13 }}>{d.sizing.assumptions.map((a) => <li key={a}>{a}</li>)}</ul>
                <p className="cz-muted" style={{ fontSize: 12 }}>Load source: {d.productDetail.loadSource} · Sun hours source: {d.marketDetail.sunSource}</p>
              </> : <p className="cz-muted">{d.energy === 'efficiency' ? 'Energy-saving controls are sized from a site audit.' : 'Not sized yet — Unite needs the product load (from a datasheet) and the market sun hours (from a solar atlas).'}</p>}
            </Card>
          </div>
          <div className="cz-stack">
            <Card title={`Demand evidence (${d.evidence.length})`} subtitle="Where this idea came from — open each notice to check it">
              <ul className="cz-list" style={{ margin: 0, paddingLeft: 18 }}>{d.evidence.map((e) => (
                <li key={e.ref} style={{ marginBottom: 8 }}>
                  {e.url ? <a href={e.url} target={e.url.startsWith('http') ? '_blank' : undefined} rel="noreferrer">{e.title}</a> : e.title}
                  <div className="cz-muted" style={{ fontSize: 12 }}>{e.kind === 'pool' ? 'Member demand pool' : `Published notice · ${e.source}`} · {day(e.date)} · matched “{e.matched.join('”, “')}”</div>
                </li>))}</ul>
            </Card>
            <Card title="Concept draft" subtitle={d.aiDraft ? (d.aiProvider === 'rules' ? 'Template — no AI model connected' : `AI draft by ${d.aiModel ?? d.aiProvider} · advisory, check before use`) : undefined}>
              {d.aiDraft ? <div style={{ whiteSpace: 'pre-wrap', fontSize: 14, lineHeight: 1.5 }}>{d.aiDraft}</div> : <p className="cz-muted">No concept drafted yet.</p>}
            </Card>
            <Card title="Join this idea" subtitle="Tell Unite how your business can take part">
              {Object.keys(d.interestsByRole).length > 0 && <p className="cz-muted" style={{ fontSize: 13 }}>Already interested: {Object.entries(d.interestsByRole).map(([k, n]) => `${n} ${PF_INTEREST_ROLES[k as PfInterestRole]?.toLowerCase() ?? k}`).join(' · ')}</p>}
              {d.mine.length > 0 && <p style={{ fontSize: 13 }}>Your business: {d.mine.map((m) => PF_INTEREST_ROLES[m.role]).join(', ')}</p>}
              {d.status === 'published' ? <>
                <Select label="Your role" value={role} onChange={(e) => setRole(e.target.value as PfInterestRole)} options={Object.entries(PF_INTEREST_ROLES).map(([k, v]) => ({ value: k, label: v }))} />
                <TextArea label="Note (optional)" rows={3} value={note} maxLength={600} placeholder="Capacity, locations, products you already make…" onChange={(e) => setNote(e.target.value)} />
                {join.error && <Alert tone="danger">{join.error}</Alert>}
                {done && <Alert tone="success">{done}</Alert>}
                <Button variant="accent" loading={join.pending} onClick={() => { setDone(null); void join.run(); }}>Register interest</Button>
              </> : <p className="cz-muted">Members can join once Unite publishes this idea.</p>}
              {d.interestList && d.interestList.length > 0 && <>
                <h3 style={{ fontSize: 14, margin: '14px 0 6px' }}>Interested businesses (Unite staff)</h3>
                <table className="cz-table"><thead><tr><th>Business</th><th>Role</th><th>Note</th></tr></thead>
                  <tbody>{d.interestList.map((x) => <tr key={x.id}><td>{x.org}</td><td>{PF_INTEREST_ROLES[x.role]}</td><td>{x.note ?? '—'}</td></tr>)}</tbody></table>
              </>}
            </Card>
          </div>
        </div>
      </>}
    </Screen>
  );
}
