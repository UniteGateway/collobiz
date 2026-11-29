'use client';
/**
 * Unite Solar microsite inside COLLABIZ — one brand, many collaboration models, one personal workspace.
 * Every figure comes from the member's own records or the admin-set rate card; nothing is illustrative.
 */
import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { OPS_STATES } from '@collabiz/types';
import { Button, ButtonLink, EmptyState, Icon, Skeleton, type IconName } from '@collabiz/ui';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';
import { photo } from '@/lib/photos';
import type { FinderProgram } from '@/components/CollabFinder';

export const US_ROLES: { code: string; role: string; title: string; sub: string; icon: IconName; tone: string; for: string[] }[] = [
  { code: 'unite_solar_agent', role: 'agent', title: 'Sales agent', sub: 'Introduce customers & earn commissions', icon: 'users', tone: 'blue', for: ['consultant', 'professional', 'job_seeker', 'student'] },
  { code: 'unite_solar_channel', role: 'channel', title: 'Channel partner', sub: 'Grow your business with partner pricing', icon: 'teams', tone: 'green', for: ['dealer', 'distributor', 'service_provider'] },
  { code: 'unite_solar_epc', role: 'epc', title: 'EPC partner', sub: 'Execute solar projects', icon: 'tenders', tone: 'orange', for: ['contractor_epc'] },
  { code: 'unite_solar_franchise', role: 'franchise', title: 'Franchise / dealer', sub: 'Sell approved solutions', icon: 'store', tone: 'violet', for: ['retail_store', 'dealer', 'startup'] },
  { code: 'unite_solar_supplier', role: 'supplier', title: 'Supplier / OEM', sub: 'Supply quality products', icon: 'box', tone: 'green', for: ['manufacturer', 'trader_exporter'] },
  { code: 'unite_solar_consultant', role: 'consultant', title: 'Technical consultant', sub: 'Provide expertise', icon: 'settings', tone: 'blue', for: ['consultant', 'professional'] },
  { code: 'unite_solar_corporate', role: 'corporate', title: 'Corporate partner', sub: 'Power your business', icon: 'building', tone: 'violet', for: ['manufacturer', 'office_bpo', 'education', 'healthcare'] },
  { code: 'unite_solar_investor', role: 'investor', title: 'Investor / JV', sub: 'Invest in solar projects', icon: 'trend', tone: 'green', for: ['investor', 'real_estate'] },
];

export function UsHero({ title = <>Power your business.<br /><span>Grow with us.</span></>, sub = 'Join our partner network and explore solar business opportunities, discounted power and collaborative growth.' }: { title?: React.ReactNode; sub?: string }) {
  return (
    <section className="cz-us-hero" aria-label="Unite Solar">
      <img src={photo('energy-panel-roof')} alt="" aria-hidden className="cz-us-hero-img" />
      <div className="cz-us-brand" aria-label="Unite Solar">
        <svg viewBox="0 0 64 64" width="64" height="64" aria-hidden><g fill="#facc15">{Array.from({ length: 12 }, (_, i) => <rect key={i} x="30" y="2" width="4" height="12" rx="2" transform={`rotate(${i * 30} 32 32)`} />)}<circle cx="32" cy="32" r="13" /></g></svg>
        <span><strong>UNITE</strong><strong className="cz-us-solar">SOLAR</strong></span>
      </div>
      <div className="cz-us-hero-text"><h1>{title}</h1><p>{sub}</p></div>
      <ul className="cz-us-hero-checks">{['Solar EPC & projects', 'PPA & open access', 'Franchise & dealership', 'Products & supply', 'Investment opportunities'].map((x) => <li key={x}><Icon name="success" size={16} />{x}</li>)}</ul>
    </section>
  );
}

/** Latest saved Collab selections → the partner role to suggest first. */
export function useRecommendedRole() {
  const prof = useQuery<{ intent: { businessTypes: string[] } | null; suggested: { businessTypes: string[] } }>('/collab/finder/profile');
  const types = prof.data?.intent?.businessTypes ?? prof.data?.suggested.businessTypes ?? [];
  return US_ROLES.find((r) => r.for.some((t) => types.includes(t)))?.role ?? null;
}

export function JoinCards({ selected, onSelect, recommended }: { selected: string | null; onSelect: (role: string) => void; recommended: string | null }) {
  return (
    <div className="cz-us-roles" role="radiogroup" aria-label="Partner type">
      {US_ROLES.map((r) => (
        <button key={r.role} type="button" role="radio" aria-checked={selected === r.role} className="cz-us-role" data-tone={r.tone} data-role={r.role} onClick={() => onSelect(r.role)}>
          <Icon name={r.icon} size={30} /><strong>{r.title}</strong><small>{r.sub}</small>
          {recommended === r.role && <span className="cz-us-rec">Suggested for you</span>}
          {selected === r.role && <span className="cz-finder-tick" aria-hidden><Icon name="check" size={12} /></span>}
        </button>
      ))}
    </div>
  );
}

interface Estimate { model: string; kw: number; perWp?: number; base?: number; gst?: number; total?: number; gstBps?: number; ppa?: { tariff: number; termYears: number; minKw: number; eligible: boolean }; note: string }
const rupees = (p: number) => (p >= 1e9 ? `₹${(p / 1e9).toLocaleString('en-IN', { maximumFractionDigits: 2 })} Cr` : `₹${Math.round(p / 100).toLocaleString('en-IN')}`);
export function QuoteCard() {
  const [model, setModel] = useState('epc');
  const [kw, setKw] = useState('');
  const [state, setState] = useState('');
  const [est, setEst] = useState<Estimate | null>(null);
  const [err, setErr] = useState<string | null>(null);
  useEffect(() => {
    const n = Number(kw); setErr(null);
    if (!kw) { setEst(null); return; }
    if (!(n >= 1)) { setEst(null); setErr('Enter the plant capacity in kW'); return; }
    let live = true;
    const h = setTimeout(() => { api.get<Estimate>('/solar/estimate', { model, kw: String(n) }).then((r) => live && setEst(r)).catch((e) => live && setErr((e as Error).message)); }, 250);
    return () => { live = false; clearTimeout(h); };
  }, [model, kw]);
  const next = `/solar/new?model=${model}${kw ? `&kw=${encodeURIComponent(kw)}` : ''}${state ? `&state=${state}` : ''}`;
  return (
    <section className="cz-card cz-us-quote" aria-label="Solar quote builder">
      <header className="cz-us-head"><Icon name="documents" size={26} /><div><h2>Build your solar quote</h2><p>An instant indicative value from the Unite Solar rate card</p></div></header>
      <div className="cz-us-quote-grid">
        <label className="cz-field"><span className="cz-label">Business model</span>
          <select className="cz-select" value={model} onChange={(e) => setModel(e.target.value)}><option value="epc">Rooftop EPC</option><option value="ppa">PPA (no upfront cost)</option></select></label>
        <label className="cz-field"><span className="cz-label">Plant capacity (kW)</span><input className="cz-input" inputMode="decimal" value={kw} onChange={(e) => setKw(e.target.value.replace(/[^\d.]/g, ''))} placeholder="e.g. 250" /></label>
        <label className="cz-field"><span className="cz-label">Location</span>
          <select className="cz-select" value={state} onChange={(e) => setState(e.target.value)}><option value="">Choose state</option>{OPS_STATES.map(([c, n]) => <option key={c} value={c}>{n}</option>)}</select></label>
      </div>
      <div className="cz-us-estimate" aria-live="polite">
        {err ? <span className="cz-muted">{err}</span> : !est ? <span className="cz-muted">Enter a capacity to see the indicative value.</span>
          : est.model === 'ppa' ? (est.ppa!.eligible ? <><small>Indicative PPA tariff</small><strong>₹{(est.ppa!.tariff / 100).toFixed(2)}/kWh</strong><small>{est.ppa!.termYears} years · no upfront cost</small></>
            : <><small>PPA starts at {est.ppa!.minKw} kW</small><strong>—</strong><small>Choose Rooftop EPC for smaller plants</small></>)
          : <><small>Estimated project value</small><strong>{rupees(est.base!)}</strong><small>Excl. GST · ₹{(est.perWp! / 100).toFixed(2)}/Wp rate card</small></>}
      </div>
      {est && <p className="cz-us-fine">{est.note}</p>}
      <ButtonLink href={next} variant="accent">Create quote →</ButtonLink>
      <p className="cz-us-fine" style={{ marginTop: 8, justifyContent: 'center' }}>Have the customer’s bill? <Link href="/solar/proposal">Bill to proposal</Link> compares kit, EPC and PPA in one go.</p>
    </section>
  );
}

interface Overview { totals: { quotes: number; open: number; won: number; wonValue: number; commissionProjected: number } }
interface CollabApp { id: string; code: string; status: string; statusLabel: string; program: { code: string; title: string } }
export function useUsDashboard() {
  const ov = useQuery<Overview>('/solar/overview');
  const apps = useQuery<CollabApp[]>('/collab/applications');
  const mine = (apps.data ?? []).filter((a) => a.program.code.startsWith('unite_solar'));
  const denied = !!ov.error && (ov.error as { status?: number }).status === 403;
  return { ov, apps, mine, denied };
}
export function DashboardCard() {
  const { ov, mine, apps, denied } = useUsDashboard();
  const t = ov.data?.totals;
  const kpis: [string, string, IconName, string][] = [
    ['My applications', apps.data ? String(mine.length) : '…', 'documents', 'green'],
    ['My quotations', t ? String(t.quotes) : denied ? '—' : '…', 'contracts', 'blue'],
    ['Won projects', t ? String(t.won) : denied ? '—' : '…', 'sun', 'amber'],
    ['Commission on won orders', t ? rupees(t.commissionProjected) : denied ? '—' : '…', 'coins', 'violet'],
  ];
  return (
    <section className="cz-card cz-us-dash" aria-label="Your Unite Solar dashboard">
      <header className="cz-us-head"><Icon name="zap" size={24} /><div><h2>Your Unite Solar dashboard</h2>{denied && <p>Quotes and commissions open once you are a verified Unite Solar partner.</p>}</div><Link href="/unite-solar/workspace" className="cz-us-all">View all →</Link></header>
      <div className="cz-us-kpis">{kpis.map(([l, v, i, tone]) => <div key={l} className="cz-us-kpi" data-tone={tone}><Icon name={i} size={20} /><strong>{v}</strong><span>{l}</span></div>)}</div>
    </section>
  );
}

export function QuickActions() {
  const items: [string, string, IconName][] = [['/solar/proposal', 'Bill to proposal', 'documents'], ['/collab', 'Check opportunities', 'award'], ['/unite-solar/proposals', 'View my proposals', 'contracts'],
    ['/solar/commission', 'My commissions', 'earnings'], ['/unite-solar/projects', 'Track projects', 'projects'], ['/support', 'Contact our team', 'help']];
  return (
    <section className="cz-card cz-us-quick" aria-label="Quick actions">
      <header className="cz-us-head"><h2>Quick actions</h2><Link href="/unite-solar/workspace" className="cz-us-all">View all →</Link></header>
      <div className="cz-us-quick-grid">{items.map(([h, l, i]) => <Link key={h} href={h}><Icon name={i} size={20} />{l}</Link>)}</div>
    </section>
  );
}

interface Opp { id: string; code: string; title: string; city: string | null; region: string | null; route?: string; closesAt?: string | null }
interface Pkg { code: string; name: string; tagline: string }
export function Opportunities() {
  const [tab, setTab] = useState<'programs' | 'projects' | 'franchise'>('programs');
  const progs = useQuery<FinderProgram[]>('/collab/programs');
  const opps = useQuery<{ items: Opp[] }>(tab === 'projects' ? '/opportunities' : null, { paged: 'true', sector: 'solar', limit: '6' });
  const pk = useQuery<Pkg[]>(tab === 'franchise' ? '/network/packages' : null);
  const us = (progs.data ?? []).filter((p) => p.code.startsWith('unite_solar'));
  const tone = (s: string) => (s === 'open' ? 'green' : s === 'invite_only' ? 'violet' : 'amber');
  return (
    <section className="cz-card cz-us-opps" aria-label="Unite Solar opportunities">
      <header className="cz-us-head"><Icon name="award" size={24} /><div><h2>Unite Solar opportunities</h2></div></header>
      <div className="cz-finder-tabs" role="tablist" aria-label="Opportunities">
        <button role="tab" aria-selected={tab === 'programs'} onClick={() => setTab('programs')}>Partner programmes</button>
        <button role="tab" aria-selected={tab === 'projects'} onClick={() => setTab('projects')}>Projects & tenders</button>
        <button role="tab" aria-selected={tab === 'franchise'} onClick={() => setTab('franchise')}>Franchise plans</button>
      </div>
      {tab === 'programs' && (!progs.data ? <Skeleton height={220} /> : (
        <div className="cz-us-opp-grid">{us.slice(0, 6).map((p) => (
          <article key={p.code} className="cz-us-opp" data-program={p.code}>
            <div className="cz-us-opp-img"><img src={photo(p.photo)} alt="" aria-hidden /><span className="cz-finder-tag" data-tone={tone(p.status)}>{p.statusLabel}</span></div>
            <strong>{p.title}</strong><small>{p.model}</small><small className="cz-muted"><Icon name="location" size={12} /> {p.coverage}</small>
            <ButtonLink size="sm" variant="secondary" href={p.applyHref ?? `/unite-solar/join?role=${US_ROLES.find((r) => r.code === p.code)?.role ?? ''}`}>{p.application ? 'View application' : p.accepting ? `${p.action} →` : 'View details →'}</ButtonLink>
          </article>
        ))}</div>
      ))}
      {tab === 'projects' && (!opps.data ? <Skeleton height={220} /> : !opps.data.items.length ? <EmptyState title="No live solar projects right now" icon="sun">New solar tenders and project opportunities appear here as they are published. <Link href="/tenders">See all tenders</Link></EmptyState> : (
        <div className="cz-us-opp-grid">{opps.data.items.map((o) => (
          <article key={o.id} className="cz-us-opp"><div className="cz-us-opp-img"><img src={photo('energy-solar-sky')} alt="" aria-hidden /><span className="cz-finder-tag" data-tone="blue">{o.route === 'tender' ? 'Tender' : 'Open'}</span></div>
            <strong>{o.title}</strong><small className="cz-muted"><Icon name="location" size={12} /> {[o.city, o.region].filter(Boolean).join(', ') || 'India'}</small>
            <ButtonLink size="sm" variant="secondary" href={`/opportunities/${o.id}`}>View details →</ButtonLink></article>
        ))}</div>
      ))}
      {tab === 'franchise' && (!pk.data ? <Skeleton height={220} /> : (
        <div className="cz-us-opp-grid">{pk.data.slice(0, 6).map((p) => (
          <article key={p.code} className="cz-us-opp"><div className="cz-us-opp-img"><img src={photo('property-solar-home')} alt="" aria-hidden /><span className="cz-finder-tag" data-tone="violet">Franchise</span></div>
            <strong>{p.name}</strong><small>{p.tagline}</small>
            <ButtonLink size="sm" variant="secondary" href={`/unite-solar/apply?package=${p.code}`}>Join now →</ButtonLink></article>
        ))}</div>
      ))}
    </section>
  );
}

export function WhyNot({ children }: { children: React.ReactNode }) { return <p className="cz-us-fine">{children}</p>; }
export { Button };
