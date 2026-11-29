'use client';
/**
 * Member home, top section (design v5): hero banner with quick goals, module tiles, live figures, featured
 * opportunities, the matching agent's quick choices, business performance and the Unite brands.
 * Every figure is the member's own live data — nothing is sample or projected.
 */
import Link from 'next/link';
import { useState } from 'react';
import { api } from '@/lib/api';
import { sectorName } from '@collabiz/types';
import { Icon, Skeleton, type IconName } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { photo } from '@/lib/photos';

const inr = (minor = 0) => {
  const r = minor / 100;
  if (r >= 1e7) return `₹${(r / 1e7).toFixed(1)} Cr`;
  if (r >= 1e5) return `₹${(r / 1e5).toFixed(1)} L`;
  return `₹${Math.round(r).toLocaleString('en-IN')}`;
};

const GOALS: [string, string][] = [['Earn commissions', '/comearn'], ['Sell your products', '/partner-with-unite'], ['Get discounted power', '/powertrade/power'], ['Exchange & barter', '/xchange'], ['Find partners & investors', '/collab'], ['Launch a new business', '/launch']];
const TILES: { label: string; sub: string; href: string; icon: IconName; tone: string; img?: string }[] = [
  { label: 'COMEARN', sub: 'Earn · Offer commissions', href: '/comearn', icon: 'coins', tone: 'green', img: '/brands/comearn-mark.png' },
  { label: 'Energy & Solar', sub: 'PPA · EPC · Captive', href: '/energy', icon: 'sun', tone: 'blue' },
  { label: 'ROOFZ', sub: 'Rooftop business & leasing', href: '/businesses/roofz', icon: 'roof', tone: 'red' },
  { label: 'Business Offers', sub: 'Buy · Sell · Source', href: '/business-offers', icon: 'briefcase', tone: 'indigo' },
  { label: 'Trade & Exports', sub: 'Import · Export · Global', href: '/trading', icon: 'globe', tone: 'green' },
  { label: 'XCHANGE', sub: 'Barter · Part-cash', href: '/xchange', icon: 'barter', tone: 'violet' },
  { label: 'Franchise', sub: 'Distribute · Partner · Grow', href: '/franchise', icon: 'building', tone: 'amber' },
  { label: 'Projects & Tenders', sub: 'EPC · Govt · Private', href: '/tenders', icon: 'factory', tone: 'sky' },
  { label: 'Investments', sub: 'Equity · JV · Funding', href: '/invest', icon: 'coins', tone: 'rose' },
  { label: 'Launch', sub: 'New business', href: '/launch', icon: 'rocket', tone: 'violet' },
  { label: 'AI Match', sub: 'Smart partnering', href: '/ai/matching', icon: 'sparkles', tone: 'purple' },
];
const QUICK: [string, string][] = [['I want to buy power', '/powertrade/power'], ['I want to sell my product', '/club/products'], ['I have a rooftop or land', '/businesses/roofz'], ['I am looking for investment', '/invest'], ['I want a business partner', '/collab']];
const SECTOR_PIC: Record<string, string> = { solar: 'energy-panel-roof', power_equipment: 'industry-engineer', infrastructure: 'build-site-team', real_estate: 'property-tower', local_commerce: 'trade-warehouse', technology: 'tech-data', consulting: 'team-boardroom', ev: 'energy-ev-carport', agri_food: 'growth-seedling', financial_services: 'finance-analysis' };
const BRANDS: [string, string, string][] = [['COMEARN', '/brands/comearn.png', '/comearn'], ['Unite Solar', '/brands/sunx.png', '/businesses/sunx'], ['Unite Powertek', '/brands/unite-powertek.png', '/powertek'], ['ROOFZ', '/brands/roofz.png', '/businesses/roofz'], ['PRIZO', '/brands/prizo.png', '/businesses/prizo'], ['LeadDNA', '/brands/leaddna.png', '/businesses/leaddna'], ['UNIECO', '/brands/unieco.png', '/businesses/unieco']];

interface Opp { id: string; title: string; sector: string; city: string | null; estimatedValue: number | null; deadline: string | null }
interface Trend { months: string[]; earnings: number[]; leads: number[]; deals: number[] }

export function HomeHero({ greet, name, org, date }: { greet: string; name: string; org?: React.ReactNode; date?: string }) {
  return (
    <section className="v5-hero" aria-labelledby="v5-hero-h">
      <img className="v5-hero-img" src={photo('deal-handshake')} alt="" aria-hidden />
      <div className="v5-hero-text">
        <p className="v5-hero-greet">{date ? `${date} · ` : ''}{greet}, {name}{org ? <> · {org}</> : null}</p>
        <h1 id="v5-hero-h">Turn resources into <span>real business.</span></h1>
        <p className="v5-hero-sub">Find partners, projects, investors, buyers and opportunities across industries — from ideas to execution.</p>
        <div className="v5-hero-ctas">
          <Link href="/collab" className="v5-btn v5-btn-green"><Icon name="plus" size={16} />Post what I have</Link>
          <Link href="/marketplace" className="v5-btn v5-btn-white"><Icon name="search" size={16} />Find what I need</Link>
        </div>
      </div>
      <ul className="v5-hero-goals" aria-label="What you can do">
        {GOALS.map(([t, h]) => <li key={t}><Link href={h}><Icon name="success" size={18} />{t}</Link></li>)}
      </ul>
    </section>
  );
}

export function HomeTiles() {
  return (
    <nav className="v5-tiles" aria-label="Modules">
      {TILES.map((t) => (
        <Link key={t.label} href={t.href} className="v5-tile" data-tone={t.tone}>
          <span className="v5-tile-icon" data-img={t.img ? true : undefined}>{t.img ? <img src={t.img} alt="" /> : <Icon name={t.icon} size={26} />}</span>
          <strong>{t.label}</strong><span>{t.sub}</span>
        </Link>
      ))}
      <button type="button" className="v5-tile v5-tile-more" data-tone="grey" onClick={() => window.dispatchEvent(new Event('cz-open-apps'))}>
        <span className="v5-tile-icon"><Icon name="grid" size={26} /></span><strong>More</strong><span>Modules</span>
      </button>
    </nav>
  );
}

export function HomeFigures({ f, loading }: { f: Record<string, number>; loading: boolean }) {
  const items: [IconName, string, string, string][] = [
    ['crm', loading ? '' : inr(f.pipelineValue), 'Open pipeline', '/crm/pipeline'],
    ['leads', loading ? '' : String(f.activeLeads ?? 0), 'Active leads', '/my/leads'],
    ['projects', loading ? '' : String(f.activeProjects ?? 0), 'Active projects', '/projects'],
    ['opportunities', loading ? '' : String(f.openApplications ?? 0), 'Open applications', '/my/opportunities'],
    ['earnings', loading ? '' : inr(f.earnedUnpaid), 'Earned, not yet paid', '/earnings'],
  ];
  return (
    <div className="v5-figures">
      {items.map(([icon, v, l, h]) => (
        <Link key={l} href={h} className="v5-figure"><span className="v5-figure-icon"><Icon name={icon} size={22} /></span><span><strong>{v || <Skeleton height={24} width={70} />}</strong><span>{l}</span></span></Link>
      ))}
    </div>
  );
}

export function FeaturedOpportunities() {
  const q = useQuery<{ items: Opp[] }>('/opportunities', { paged: 'true', limit: '4', sort: 'newest' });
  return (
    <section className="v5-card v5-featured" aria-labelledby="v5-feat-h">
      <div className="v5-card-head"><h2 id="v5-feat-h"><Icon name="target" size={20} />Featured opportunities</h2><Link href="/marketplace">View all <Icon name="arrow" size={14} /></Link></div>
      {!q.data ? <Skeleton height={220} /> : !q.data.items.length ? <p className="cz-muted">New opportunities appear here as soon as they are published.</p> : (
        <div className="v5-opps">{q.data.items.map((o) => (
          <article key={o.id} className="v5-opp">
            <div className="v5-opp-img"><img src={photo(SECTOR_PIC[o.sector] ?? 'team-meeting')} alt="" loading="lazy" /><span>{sectorName(o.sector)}</span></div>
            <h3>{o.title}</h3>
            <p>{[o.city, o.estimatedValue ? inr(o.estimatedValue) : null].filter(Boolean).join(' · ') || ' '}</p>
            <Link href={`/opportunities/${o.id}`} className="v5-btn v5-btn-outline" aria-label={`Explore: ${o.title}`}>Explore</Link>
          </article>
        ))}</div>
      )}
    </section>
  );
}

export function MatchAgent() {
  return (
    <section className="v5-agent" aria-labelledby="v5-agent-h">
      <div className="v5-agent-head"><h2 id="v5-agent-h"><Icon name="sparkles" size={20} />Matching agent</h2><Link href="/ai/matching" className="v5-pill">Match now <Icon name="arrow" size={13} /></Link></div>
      <div className="v5-agent-body">
        <div>
          <p>Find the right business, energy, product or investment match — with the reason for every suggestion.</p>
          <ul>{['Partners & clients', 'Power & energy deals', 'Product buyers & suppliers', 'Investment & funding'].map((t) => <li key={t}><Icon name="success" size={16} />{t}</li>)}</ul>
        </div>
        <div className="v5-quick"><strong><Icon name="zap" size={16} />Quick match</strong>{QUICK.map(([t, h]) => <Link key={t} href={h}>{t}<Icon name="next" size={14} /></Link>)}</div>
      </div>
    </section>
  );
}

export function BusinessPerformance({ f, trend }: { f: Record<string, number>; trend?: Trend }) {
  const max = Math.max(1, ...(trend?.deals ?? [0]));
  const maxL = Math.max(1, ...(trend?.leads ?? [0]));
  const mon = (m: string) => new Date(`${m}-01T00:00:00Z`).toLocaleDateString('en-IN', { month: 'short', timeZone: 'UTC' });
  return (
    <section className="v5-card v5-perf" aria-labelledby="v5-perf-h">
      <div className="v5-card-head"><h2 id="v5-perf-h"><Icon name="trend" size={20} />My business performance</h2><Link href="/performance">Details <Icon name="arrow" size={14} /></Link></div>
      <div className="v5-perf-grid">
        <div className="v5-perf-kpis">
          <div data-tone="green"><Icon name="earnings" size={22} /><strong>{inr(f.earnedUnpaid)}</strong><span>Earned (commissions)</span></div>
          <div data-tone="blue"><Icon name="trend" size={22} /><strong>{inr(f.pipelineValue)}</strong><span>Pipeline value</span></div>
          <div data-tone="amber"><Icon name="coins" size={22} /><strong>{f.openDeals ?? 0}</strong><span>Deals in progress</span></div>
          <div data-tone="indigo"><Icon name="teams" size={22} /><strong>{f.activeProjects ?? 0}</strong><span>Active projects</span></div>
        </div>
        <figure className="v5-chart" aria-label="New deal value (bars) and leads registered (line), last six months">
          {!trend ? <Skeleton height={160} /> : (
            <>
              <svg viewBox="0 0 300 150" preserveAspectRatio="none" role="img" aria-hidden>
                {trend.deals.map((v, i) => <rect key={i} x={12 + i * 48} y={130 - (v / max) * 110} width="26" height={(v / max) * 110} rx="4" className="v5-bar" />)}
                <polyline fill="none" className="v5-line" points={trend.leads.map((v, i) => `${25 + i * 48},${130 - (v / maxL) * 110}`).join(' ')} />
                {trend.leads.map((v, i) => <circle key={i} cx={25 + i * 48} cy={130 - (v / maxL) * 110} r="3.5" className="v5-dot" />)}
              </svg>
              <figcaption><span>{trend.months.map(mon).join(' · ')}</span><span><i className="v5-k-bar" />Deal value <i className="v5-k-line" />Leads</span></figcaption>
            </>
          )}
        </figure>
      </div>
    </section>
  );
}

export function EcosystemBrands() {
  return (
    <section className="v5-card v5-brands" aria-labelledby="v5-br-h">
      <div className="v5-card-head"><div><p className="v5-eyebrow">Unite ecosystem</p><h2 id="v5-br-h">One platform. Many opportunities.</h2></div><Link href="/ventures">All Unite businesses <Icon name="arrow" size={14} /></Link></div>
      <div className="v5-brand-grid">{BRANDS.map(([n, src, h]) => <Link key={n} href={h} title={n}><img src={src} alt={n} loading="lazy" /></Link>)}</div>
    </section>
  );
}

/** "My Action Plan – This Week": the member's ACTION OS items due this week (and anything overdue). Ticking one marks
 *  it done through ACTION OS, exactly as on the action board. */
interface PlanItem { id: string; title: string; dueAt: string | null; band: string; recordUrl: string; status: string }
export function ActionPlan() {
  const q = useQuery<{ items: PlanItem[] }>('/action-os/dashboard');
  const [busy, setBusy] = useState('');
  const [err, setErr] = useState('');
  const today = new Date(); const week = new Date(today.getTime() + 7 * 86400_000);
  const due = (d: string | null) => {
    if (!d) return { label: 'This week', tone: 'normal' };
    const days = Math.floor((new Date(d).setHours(0, 0, 0, 0) - new Date(today).setHours(0, 0, 0, 0)) / 86400_000);
    return days < 0 ? { label: 'Overdue', tone: 'over' } : days === 0 ? { label: 'Today', tone: 'soon' } : days === 1 ? { label: 'Tomorrow', tone: 'soon' } : { label: 'This week', tone: 'normal' };
  };
  const items = (q.data?.items ?? []).filter((n) => n.status !== 'done' && (!n.dueAt || new Date(n.dueAt) <= week)).slice(0, 5);
  const done = async (id: string) => { setBusy(id); setErr(''); try { await api.post(`/action-os/notices/${id}/complete`, {}); q.reload(); } catch (e) { setErr((e as Error).message); } finally { setBusy(''); } };
  return (
    <section className="v5-card v5-plan" aria-labelledby="v5-plan-h">
      <div className="v5-card-head"><h2 id="v5-plan-h"><Icon name="sparkles" size={20} />My action plan – this week</h2><span className="v5-plan-date">{today.toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' })}</span></div>
      {err && <p className="cz-muted" role="alert" style={{ color: '#B42318' }}>{err}</p>}
      {!q.data ? <Skeleton height={180} /> : !items.length ? <p className="cz-muted">Nothing due this week. New deadlines, collections and approvals appear here as they happen.</p> : (
        <ul className="v5-plan-list">{items.map((n) => { const d = due(n.dueAt); return (
          <li key={n.id}>
            <input type="checkbox" aria-label={`Mark done: ${n.title}`} disabled={busy === n.id} onChange={() => done(n.id)} />
            <Link href={n.recordUrl || '/action-os'} title={n.title}>{n.title}</Link>
            <span className="v5-plan-due" data-tone={d.tone}>{d.label}</span>
          </li>
        ); })}</ul>
      )}
      <Link href="/action-os" className="v5-btn v5-btn-navy v5-plan-all">View full action plan <Icon name="arrow" size={15} /></Link>
    </section>
  );
}
