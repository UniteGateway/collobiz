'use client';
import { useState } from 'react';
import { Alert, EmptyState, Select, Skeleton, TextInput } from '@collabiz/ui';
import { PF_STATUS, type PfStatus } from '@collabiz/types';
import { Screen, ApiErrorView } from '@/components/Screen';
import { OpsCard } from '@/components/Ops';
import { useQuery } from '@/lib/hooks';

export interface PfCard {
  id: string; code: string; title: string; pitch: string; product: string; category: string; energy: string; energyLabel: string; market: string; marketCode: string; country: string;
  score: number; scoreLabel: string | null; evidenceCount: number; status: PfStatus; hasDraft: boolean; ventureOpportunityId: string | null; interests: number; lastScanAt: string;
}
interface List { staff: boolean; ideas: PfCard[]; markets: { code: string; name: string }[]; energies: { key: string; label: string }[]; lastScan: { startedAt: string; signals: number } | null; provider: string }
const tone = (s: number) => (s >= 70 ? 'green' : s >= 45 ? 'amber' : 'navy') as 'green' | 'amber' | 'navy';

/** Unite Product Factory — renewable-energy product ideas built from real demand evidence. */
export default function ProductFactory() {
  const [q, setQ] = useState(''); const [market, setMarket] = useState(''); const [energy, setEnergy] = useState(''); const [status, setStatus] = useState('');
  const qs = new URLSearchParams(Object.entries({ q, market, energy, status }).filter(([, v]) => v)).toString();
  const r = useQuery<List>(`/product-factory/ideas${qs ? `?${qs}` : ''}`);
  const d = r.data;
  return (
    <Screen page={{ key: 'product-factory', title: 'Product Factory', access: 'partner' }} eyebrow="Unite · new products"
      description="New products made by combining everyday equipment with solar and renewable energy, for markets where we found real demand. Join an idea as a manufacturer, distributor, installer, investor or buyer.">
      <Alert tone="info" title="How ideas are made">
        Every day the Product Factory checks published tenders and member demand pools against a catalogue of products, energy options and markets. Each idea links to the notices it came from. Scores rank demand signals — they are not sales forecasts — and sizes are estimates.
      </Alert>
      <div className="cz-grid cz-grid-4" style={{ margin: '14px 0' }}>
        <TextInput label="Search" placeholder="Conveyor, water, cold storage…" value={q} onChange={(e) => setQ(e.target.value)} />
        <Select label="Market" value={market} onChange={(e) => setMarket(e.target.value)} options={[{ value: '', label: 'All markets' }, ...(d?.markets ?? []).map((m) => ({ value: m.code, label: m.name }))]} />
        <Select label="Energy" value={energy} onChange={(e) => setEnergy(e.target.value)} options={[{ value: '', label: 'All energy options' }, ...(d?.energies ?? []).map((x) => ({ value: x.key, label: x.label }))]} />
        {d?.staff && <Select label="Status (Unite staff)" value={status} onChange={(e) => setStatus(e.target.value)} options={[{ value: '', label: 'All except rejected' }, ...Object.entries(PF_STATUS).map(([k, v]) => ({ value: k, label: v })), { value: 'all', label: 'Everything' }]} />}
      </div>
      {d?.lastScan && <p className="cz-muted" style={{ fontSize: 13 }}>Last scan {new Date(d.lastScan.startedAt).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })} · {d.lastScan.signals} demand signals checked</p>}
      {r.error ? <ApiErrorView error={r.error} onRetry={r.reload} /> : !d ? <Skeleton height={260} /> : !d.ideas.length
        ? <EmptyState title={d.staff ? 'No ideas match' : 'No published ideas yet'} icon="factory">{d.staff ? 'Run a scan from the admin console, or change the filters.' : 'Unite publishes new product ideas here as demand is found. Check back soon.'}</EmptyState>
        : <div className="cz-ops-grid">{d.ideas.map((i) => (
          <OpsCard key={i.id} href={`/product-factory/${i.code}`} testId="pf-card" tone={tone(i.score)} eyebrow={`${i.category} · ${i.market}`} title={i.title} text={i.pitch}
            badges={d.staff ? <span className="cz-muted">{PF_STATUS[i.status]}</span> : undefined}
            meta={[['Demand score', <span key="s"><strong>{i.score}</strong>/100 · {i.scoreLabel}</span>], ['Evidence', `${i.evidenceCount} source${i.evidenceCount === 1 ? '' : 's'}`], ['Energy', i.energyLabel], ['Interested', String(i.interests)]]} />
        ))}</div>}
    </Screen>
  );
}
