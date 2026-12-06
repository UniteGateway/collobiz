'use client';
/**
 * Unite Product Factory — run and review the daily demand scan, publish ideas to members, ask the AI model (Ollama) for
 * concept drafts, send ideas to Venture AI, and keep the product catalogue and markets up to date. Loads and sun hours
 * are entered with their source; ideas without evidence cannot be published.
 */
import { useState } from 'react';
import { Alert, Button, Card, Checkbox, LoadingState, Select, TextInput } from '@collabiz/ui';
import { DEFAULT_PF_SETTINGS, PF_ENERGY, PF_ENERGY_KEYS, PF_STATUS, type PfEnergy, type PfSettings, type PfStatus } from '@collabiz/types';
import { BannerHeader } from '@/components/Banner';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Product { id: string; name: string; category: string; description: string; keywords: string[]; energyFit: PfEnergy[]; loadKw: number | null; hoursPerDay: number | null; loadSource: string | null; active: boolean }
interface Market { code: string; name: string; country: string; region: string | null; keywords: string[]; peakSunHours: number | null; sunSource: string | null; active: boolean }
interface Run { id: string; trigger: string; status: string; signals: number; candidates: number; added: number; updated: number; drafted: number; error: string | null; startedAt: string }
interface Overview { products: Product[]; markets: Market[]; runs: Run[]; settings: PfSettings; counts: Record<string, number>; provider: string; model: string | null }
interface Idea { id: string; code: string; title: string; market: string; score: number; scoreLabel: string | null; evidenceCount: number; status: PfStatus; hasDraft: boolean; ventureOpportunityId: string | null; interests: number }
const when = (d: string) => new Date(d).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });
const num = (v: string) => (v.trim() === '' ? null : Number(v));
const list = (v: string) => v.split(',').map((x) => x.trim()).filter(Boolean);

export default function ProductFactoryAdmin() {
  const o = useQuery<Overview>('/admin/product-factory');
  const [status, setStatus] = useState<string>('new');
  const ideas = useQuery<{ ideas: Idea[] }>(`/product-factory/ideas?status=${status}&limit=200`);
  const [msg, setMsg] = useState<string | null>(null);
  const act = useMutation(async (fn: () => Promise<string | void>) => { setMsg(null); const m = await fn(); if (m) setMsg(m); o.reload(); ideas.reload(); });
  const [s, setS] = useState<PfSettings | null>(null);
  const [np, setNp] = useState({ name: '', category: '', description: '', keywords: '', energyFit: ['solar'] as PfEnergy[] });
  const [nm, setNm] = useState({ code: '', name: '', country: '', region: '', keywords: '' });
  const [edit, setEdit] = useState<Record<string, Record<string, string>>>({});
  const ev = (k: string, f: string, d: string) => edit[k]?.[f] ?? d;
  const setEv = (k: string, f: string, v: string) => setEdit({ ...edit, [k]: { ...edit[k], [f]: v } });

  if (o.error) return <ApiErrorView error={o.error} onRetry={o.reload} />;
  if (!o.data) return <LoadingState />;
  const d = o.data; const settings = s ?? d.settings ?? DEFAULT_PF_SETTINGS;
  const ai = d.provider === 'ollama' ? `Ollama (${d.model})` : d.provider === 'anthropic' ? `Claude (${d.model})` : 'none — template drafts';
  const setStatusOf = (id: string, st: PfStatus) => act.run(async () => { await api.post(`/admin/product-factory/ideas/${id}/status`, { status: st }); return `Marked ${PF_STATUS[st].toLowerCase()}`; });

  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Product Factory" description="New renewable-energy products from real demand: the daily scan combines the catalogue with energy options and markets, finds matching tenders and demand pools, and ranks the ideas. You decide what members see." />
      {act.error && <Alert tone="danger">{act.error}</Alert>}
      {msg && <Alert tone="success">{msg}</Alert>}

      <Card title="1. Daily scan" subtitle={`AI model: ${ai} · ideas: ${Object.entries(d.counts).map(([k, n]) => `${n} ${PF_STATUS[k as PfStatus]?.toLowerCase() ?? k}`).join(' · ') || 'none yet'}`}
        actions={<Button variant="accent" loading={act.pending} onClick={() => act.run(async () => { const r = await api.post<Run>('/admin/product-factory/scan', {}); return `Scan finished: ${r.signals} signals, ${r.added} new ideas, ${r.updated} updated, ${r.drafted} drafted`; })}>Scan now</Button>}>
        {d.provider === 'rules' && <Alert tone="warning" title="No AI model connected">Concept drafts are templates. To use Ollama, set AI_PROVIDER=ollama and OLLAMA_URL on the API server and download the model (see docs/product-factory.md).</Alert>}
        <div className="cz-table-wrap"><table className="cz-table" aria-label="Recent scans"><thead><tr><th>Started</th><th>How</th><th>Result</th><th>Signals</th><th>Combinations</th><th>New</th><th>Updated</th><th>Drafted</th></tr></thead>
          <tbody>{d.runs.length ? d.runs.map((r) => <tr key={r.id}><td>{when(r.startedAt)}</td><td>{r.trigger}</td><td>{r.status}{r.error ? ` — ${r.error}` : ''}</td><td>{r.signals}</td><td>{r.candidates}</td><td>{r.added}</td><td>{r.updated}</td><td>{r.drafted}</td></tr>)
            : <tr><td colSpan={8} className="cz-muted">No scans yet.</td></tr>}</tbody></table></div>
      </Card>

      <Card title="2. Ideas" subtitle="Publish to show an idea to members. Only ideas with evidence can be published."
        actions={<Select label="Show" value={status} onChange={(e) => setStatus(e.target.value)} options={[...Object.entries(PF_STATUS).map(([k, v]) => ({ value: k, label: v })), { value: 'all', label: 'Everything' }]} />}>
        {ideas.error ? <ApiErrorView error={ideas.error} onRetry={ideas.reload} /> : !ideas.data ? <LoadingState /> : !ideas.data.ideas.length ? <p className="cz-muted">No ideas with this status.</p> :
          <div className="cz-table-wrap"><table className="cz-table" aria-label="Ideas"><thead><tr><th>Idea</th><th>Score</th><th>Evidence</th><th>Interest</th><th>Actions</th></tr></thead>
            <tbody>{ideas.data.ideas.map((i) => <tr key={i.id}>
              <td><strong>{i.title}</strong><div className="cz-muted" style={{ fontSize: 12 }}>{i.code} · {PF_STATUS[i.status]}{i.hasDraft ? ' · concept drafted' : ''}{i.ventureOpportunityId ? ' · in Venture AI' : ''}</div></td>
              <td>{i.score} <span className="cz-muted">{i.scoreLabel}</span></td><td>{i.evidenceCount}</td><td>{i.interests}</td>
              <td><div className="cz-row" style={{ gap: 6, flexWrap: 'wrap' }}>
                {i.status !== 'shortlisted' && i.status !== 'published' && <Button size="sm" variant="secondary" onClick={() => setStatusOf(i.id, 'shortlisted')}>Shortlist</Button>}
                {i.status !== 'published' && <Button size="sm" variant="accent" onClick={() => setStatusOf(i.id, 'published')}>Publish</Button>}
                {i.status !== 'rejected' && <Button size="sm" variant="ghost" onClick={() => setStatusOf(i.id, 'rejected')}>Reject</Button>}
                <Button size="sm" variant="secondary" onClick={() => act.run(async () => { await api.post(`/admin/product-factory/ideas/${i.id}/draft`, {}); return `Concept drafted for ${i.code}`; })}>{i.hasDraft ? 'Redraft' : 'Draft concept'}</Button>
                {!i.ventureOpportunityId && (i.status === 'shortlisted' || i.status === 'published') && <Button size="sm" variant="secondary" onClick={() => act.run(async () => { const r = await api.post<{ code: string }>(`/admin/product-factory/ideas/${i.id}/venture`, {}); return `Sent to Venture AI as ${r.code} (draft)`; })}>To Venture AI</Button>}
              </div></td></tr>)}</tbody></table></div>}
      </Card>

      <Card title="3. Product catalogue" subtitle="Keywords find matching tenders. Enter a load only from a datasheet, with its source — it is used for solar sizing.">
        <div className="cz-table-wrap"><table className="cz-table" aria-label="Products"><thead><tr><th>Product</th><th>Energy options</th><th>Load kW</th><th>Hours/day</th><th>Load source</th><th>Active</th><th /></tr></thead>
          <tbody>{d.products.map((p) => <tr key={p.id}>
            <td><strong>{p.name}</strong><div className="cz-muted" style={{ fontSize: 12 }}>{p.category} · {p.keywords.join(', ')}</div></td>
            <td style={{ fontSize: 12 }}>{p.energyFit.map((e) => PF_ENERGY[e]?.short ?? e).join(', ')}</td>
            <td><TextInput label="Load kW" inputMode="decimal" value={ev(p.id, 'loadKw', p.loadKw?.toString() ?? '')} onChange={(e) => setEv(p.id, 'loadKw', e.target.value)} /></td>
            <td><TextInput label="Hours a day" inputMode="decimal" value={ev(p.id, 'hoursPerDay', p.hoursPerDay?.toString() ?? '')} onChange={(e) => setEv(p.id, 'hoursPerDay', e.target.value)} /></td>
            <td><TextInput label="Source" value={ev(p.id, 'loadSource', p.loadSource ?? '')} onChange={(e) => setEv(p.id, 'loadSource', e.target.value)} /></td>
            <td><Checkbox label="Active" checked={p.active} onChange={(e) => act.run(async () => { await api.patch(`/admin/product-factory/products/${p.id}`, { active: e.target.checked }); })} /></td>
            <td><Button size="sm" variant="secondary" onClick={() => act.run(async () => { await api.patch(`/admin/product-factory/products/${p.id}`, { loadKw: num(ev(p.id, 'loadKw', p.loadKw?.toString() ?? '')), hoursPerDay: num(ev(p.id, 'hoursPerDay', p.hoursPerDay?.toString() ?? '')), loadSource: ev(p.id, 'loadSource', p.loadSource ?? '') || null }); return `Saved ${p.name}`; })}>Save</Button></td>
          </tr>)}</tbody></table></div>
        <h3 style={{ fontSize: 15, margin: '16px 0 8px' }}>Add a product</h3>
        <div className="cz-grid cz-grid-2">
          <TextInput label="Name" value={np.name} onChange={(e) => setNp({ ...np, name: e.target.value })} />
          <TextInput label="Category" value={np.category} onChange={(e) => setNp({ ...np, category: e.target.value })} />
          <TextInput label="Description" value={np.description} onChange={(e) => setNp({ ...np, description: e.target.value })} />
          <TextInput label="Keywords (comma separated)" hint="Words used in tenders, e.g. cold room, cold storage" value={np.keywords} onChange={(e) => setNp({ ...np, keywords: e.target.value })} />
        </div>
        <div className="cz-row" style={{ gap: 12, flexWrap: 'wrap', margin: '8px 0' }}>{PF_ENERGY_KEYS.map((k) => <Checkbox key={k} label={PF_ENERGY[k].label} checked={np.energyFit.includes(k)} onChange={(e) => setNp({ ...np, energyFit: e.target.checked ? [...np.energyFit, k] : np.energyFit.filter((x) => x !== k) })} />)}</div>
        <Button variant="accent" onClick={() => act.run(async () => { await api.post('/admin/product-factory/products', { ...np, keywords: list(np.keywords) }); setNp({ name: '', category: '', description: '', keywords: '', energyFit: ['solar'] }); return 'Product added — it is included from the next scan'; })}>Add product</Button>
      </Card>

      <Card title="4. Markets" subtitle="Keywords and country tie a notice to a market. Peak sun hours need a source (e.g. a national solar resource atlas).">
        <div className="cz-table-wrap"><table className="cz-table" aria-label="Markets"><thead><tr><th>Market</th><th>Sun hours</th><th>Source</th><th>Active</th><th /></tr></thead>
          <tbody>{d.markets.map((m) => <tr key={m.code}>
            <td><strong>{m.name}</strong> <span className="cz-muted">({m.country})</span><div className="cz-muted" style={{ fontSize: 12 }}>{m.keywords.join(', ')}</div></td>
            <td><TextInput label="Peak sun hours" inputMode="decimal" value={ev(m.code, 'sun', m.peakSunHours?.toString() ?? '')} onChange={(e) => setEv(m.code, 'sun', e.target.value)} /></td>
            <td><TextInput label="Source" value={ev(m.code, 'src', m.sunSource ?? '')} onChange={(e) => setEv(m.code, 'src', e.target.value)} /></td>
            <td><Checkbox label="Active" checked={m.active} onChange={(e) => act.run(async () => { await api.patch(`/admin/product-factory/markets/${m.code}`, { active: e.target.checked }); })} /></td>
            <td><Button size="sm" variant="secondary" onClick={() => act.run(async () => { await api.patch(`/admin/product-factory/markets/${m.code}`, { peakSunHours: num(ev(m.code, 'sun', m.peakSunHours?.toString() ?? '')), sunSource: ev(m.code, 'src', m.sunSource ?? '') || null }); return `Saved ${m.name}`; })}>Save</Button></td>
          </tr>)}</tbody></table></div>
        <h3 style={{ fontSize: 15, margin: '16px 0 8px' }}>Add a market</h3>
        <div className="cz-grid cz-grid-2">
          <TextInput label="Code" hint="Lower-case, e.g. oman" value={nm.code} onChange={(e) => setNm({ ...nm, code: e.target.value })} />
          <TextInput label="Name" value={nm.name} onChange={(e) => setNm({ ...nm, name: e.target.value })} />
          <TextInput label="Country (2 letters)" value={nm.country} maxLength={2} onChange={(e) => setNm({ ...nm, country: e.target.value })} />
          <TextInput label="Region" value={nm.region} onChange={(e) => setNm({ ...nm, region: e.target.value })} />
          <TextInput label="Keywords (comma separated)" hint="Place names and local issues, e.g. muscat, water scarcity" value={nm.keywords} onChange={(e) => setNm({ ...nm, keywords: e.target.value })} />
        </div>
        <Button variant="accent" onClick={() => act.run(async () => { await api.post('/admin/product-factory/markets', { ...nm, region: nm.region || null, keywords: list(nm.keywords) }); setNm({ code: '', name: '', country: '', region: '', keywords: '' }); return 'Market added — it is included from the next scan'; })}>Add market</Button>
      </Card>

      <Card title="5. Settings">
        <div className="cz-grid cz-grid-2">
          <Checkbox label="Run the scan every day" checked={settings.autoScan} onChange={(e) => setS({ ...settings, autoScan: e.target.checked })} />
          <TextInput label="Daily time (IST, HH:MM)" value={settings.runAtIst} onChange={(e) => setS({ ...settings, runAtIst: e.target.value })} />
          <TextInput label="AI concept drafts after each scan (top ideas, 0 = off)" inputMode="numeric" value={String(settings.autoDraftTop)} onChange={(e) => setS({ ...settings, autoDraftTop: Number(e.target.value) || 0 })} />
          <TextInput label="Minimum evidence items to keep an idea" inputMode="numeric" value={String(settings.minEvidence)} onChange={(e) => setS({ ...settings, minEvidence: Number(e.target.value) || 0 })} />
        </div>
        <Button variant="accent" onClick={() => act.run(async () => { await api.put('/admin/product-factory/settings', settings); setS(null); return 'Settings saved'; })}>Save settings</Button>
      </Card>
    </div>
  );
}
