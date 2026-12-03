'use client';
/**
 * COLLABIZ Business Intelligence Engine — member feed of real opportunities found at official sources and approved by
 * Unite. Every card shows its source and links to the official notice. Missing values say "Not disclosed".
 */
import Link from 'next/link';
import { useState } from 'react';
import { bieCountryName, countryFlag, qualityBand, QUALITY_MAX, QUALITY_NOTE } from '@collabiz/types';
import { Icon, Skeleton } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';

export interface BieItem {
  id: string; kind: string; title: string; summary: string | null; organisation: string | null; refNo: string | null; url: string; publishedOn: string | null; closesOn: string | null;
  sector: string | null; state: string | null; source: string; sourceCode: string; foundOn: string; categories: string[]; country: string | null;
  value: string; quantity: string; eligibility: string; contact: { name: string | null; email: string | null; phone: string | null; note: string } | null;
  documents: { label: string; url: string }[]; quality: number; qualityParts: Record<string, number>; verification: string; lastCheckedAt: string; note: string;
  match: { score: number; label: string | null; reasons: string[] } | null;
  aiSummary: { text: string; model: string | null; note: string } | null;
}
interface Today {
  generatedAt: string; personalised: boolean; newToday: number;
  categories: { code: string; label: string; short: string; count: number }[];
  countries: { code: string; count: number }[];
  items: BieItem[];
  agents: { code: string; name: string; job: string; active: boolean; note: string | null; sources: { code: string; name: string; enabled: boolean; lastRunAt: string | null; lastStatus: string | null }[] }[];
}

const fmt = (d: string | null) => (d ? new Date(`${d.slice(0, 10)}T00:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : null);
const left = (d: string | null) => (d ? Math.ceil((new Date(`${d}T23:59:59`).getTime() - Date.now()) / 86400000) : null);
const CHIPS: { label: string; category?: string; href?: string }[] = [
  { label: 'Tenders', category: 'tender' }, { label: 'Partner', category: 'collaboration' }, { label: 'Invest', category: 'investment' }, { label: 'Export', category: 'trade' },
  { label: 'Earn', href: '/comearn' }, { label: 'OEM', category: 'manufacturing' }, { label: 'Energy', category: 'energy' }, { label: 'Subcontract', category: 'subcontracting' },
  { label: 'Xchange', href: '/xchange' }, { label: 'Powertrade', href: '/powertrade' },
];
const PART_LABEL: Record<string, string> = { source: 'Source reliability', company: 'Organisation named', freshness: 'Information freshness', completeness: 'Data completeness', clarity: 'Commercial clarity' };

export function BieCard({ i }: { i: BieItem }) {
  const [open, setOpen] = useState(false);
  const days = left(i.closesOn);
  const internal = i.url.startsWith('/'); // member posts and Unite offers open inside COLLABIZ
  const teamHref = `/teams/new?kind=consortium&name=${encodeURIComponent(i.title.slice(0, 110))}&purpose=${encodeURIComponent(`Bid together for: ${i.title}\nSource: ${i.source} — ${i.url}`)}`;
  return (
    <article className="cz-bie-card" data-bie={i.id}>
      <div className="cz-bie-meta">
        <span className="cz-bie-flag" aria-hidden>{countryFlag(i.country)}</span>
        <span>{[bieCountryName(i.country) ?? 'Country not stated', i.categories.includes('energy') ? 'Renewable energy' : null, i.kind === 'award' ? 'Contract awarded' : i.kind === 'tender' ? 'Tender' : i.kind === 'project' ? 'Proposed project' : i.kind === 'post' ? 'Member post' : i.kind === 'offer' ? 'Unite offer' : 'Scheme'].filter(Boolean).join(' · ')}</span>
        {i.match?.label && <span className="cz-finder-tag" data-tone="green" title={i.match.reasons.join(' · ')}>{i.match.label}</span>}
      </div>
      {internal ? <Link href={i.url} className="cz-bie-title">{i.title}</Link>
        : <a href={i.url} target="_blank" rel="noopener noreferrer" className="cz-bie-title">{i.title} <Icon name="external" size={13} /></a>}
      {i.aiSummary && <p className="cz-bie-ai" title={i.aiSummary.note}><span className="cz-finder-tag" data-tone="sky">AI summary · draft</span> {i.aiSummary.text}</p>}
      <div className="cz-bie-facts">
        <div><small>Value</small><strong>{i.value}</strong></div>
        <div><small>Deadline</small><strong>{i.closesOn ? `${fmt(i.closesOn)}${days != null && days <= 14 ? ` · ${days <= 0 ? 'today' : `${days} d`}` : ''}` : 'Not disclosed'}</strong></div>
        <div><small>Organisation</small><strong>{i.organisation ?? 'Not disclosed'}</strong></div>
        <button type="button" className="cz-bie-quality" data-band={qualityBand(i.quality)} onClick={() => setOpen(!open)} aria-expanded={open}><small>Quality</small><strong>{i.quality}/100</strong></button>
      </div>
      {open && (
        <div className="cz-bie-detail">
          <ul className="cz-bie-parts">{Object.entries(QUALITY_MAX).map(([k, max]) => <li key={k}><span>{PART_LABEL[k]}</span><meter min={0} max={max} value={i.qualityParts[k] ?? 0} /><b>{i.qualityParts[k] ?? 0}/{max}</b></li>)}</ul>
          <p className="cz-muted" style={{ fontSize: 12 }}>{QUALITY_NOTE}</p>
          {i.summary && <p style={{ fontSize: 13 }}>{i.summary}</p>}
          {i.aiSummary && <p className="cz-muted" style={{ fontSize: 12 }}>{i.aiSummary.note}{i.aiSummary.model ? ` (model: ${i.aiSummary.model.replace(/^\w+:/, '')})` : ''}.</p>}
          <dl className="cz-bie-dl">
            {i.refNo && <><dt>Reference</dt><dd>{i.refNo}</dd></>}
            <dt>Quantity</dt><dd>{i.quantity}</dd>
            <dt>Eligibility</dt><dd>{i.eligibility}</dd>
            {i.contact && <><dt>Official contact</dt><dd>{[i.contact.name, i.contact.email, i.contact.phone].filter(Boolean).join(' · ')}<br /><small className="cz-muted">{i.contact.note}</small></dd></>}
            {!!i.documents.length && <><dt>Documents</dt><dd>{i.documents.map((d) => <a key={d.url} href={d.url} target="_blank" rel="noopener noreferrer">{d.label}</a>)}</dd></>}
            {i.match && <><dt>Why it fits you</dt><dd>{i.match.reasons.join(' · ') || 'Not a close fit for your profile'}</dd></>}
          </dl>
        </div>
      )}
      <div className="cz-bie-foot">
        <small className="cz-muted">Source: {i.source} · found {fmt(i.foundOn)} · checked {fmt(i.lastCheckedAt)}</small>
        <span className="cz-row" style={{ gap: 8 }}>
          <Link className="cz-btn cz-btn-secondary cz-btn-sm" href={teamHref}>Form a team</Link>
          {internal ? <Link className="cz-btn cz-btn-primary cz-btn-sm" href={i.url}>{i.kind === 'offer' ? 'View offer' : 'Open on COLLABIZ'}</Link>
            : <a className="cz-btn cz-btn-primary cz-btn-sm" href={i.url} target="_blank" rel="noopener noreferrer">Official notice</a>}
        </span>
      </div>
    </article>
  );
}

/** Full page feed with search, category chips and country filter. */
export function BieFeed({ compact = false }: { compact?: boolean }) {
  const [category, setCategory] = useState('');
  const [country, setCountry] = useState('');
  const [q, setQ] = useState('');
  const [term, setTerm] = useState('');
  const r = useQuery<Today>('/bie/today', { ...(category ? { category } : {}), ...(country ? { country } : {}), ...(term ? { q: term } : {}) });
  const d = r.data;
  const items = compact ? d?.items.slice(0, 3) : d?.items;
  return (
    <section className={`cz-bie${compact ? ' cz-bie-compact' : ''}`} aria-label="Today’s opportunities">
      {!compact && (
        <div className="cz-bie-hero">
          <span className="cz-bie-eyebrow">COLLABIZ AI INTELLIGENCE</span>
          <h1>Discover your next big deal.</h1>
          <p>Opportunities from official sources, checked and updated every day{d?.personalised ? ', ranked for your business' : ''}.</p>
          <form className="cz-bie-search" onSubmit={(e) => { e.preventDefault(); setTerm(q.trim()); }}>
            <Icon name="search" size={18} />
            <input aria-label="Search opportunities" placeholder="Search global business opportunities" value={q} onChange={(e) => setQ(e.target.value)} />
            <button type="submit" className="cz-btn cz-btn-primary cz-btn-sm">Search</button>
          </form>
        </div>
      )}
      <div className="cz-bie-chips" role="toolbar" aria-label="Categories">
        <button type="button" className="cz-bie-chip" aria-pressed={!category} onClick={() => setCategory('')}>All</button>
        {CHIPS.map((c) => c.href
          ? <Link key={c.label} href={c.href} className="cz-bie-chip">{c.label} <Icon name="arrow" size={12} /></Link>
          : <button key={c.label} type="button" className="cz-bie-chip" aria-pressed={category === c.category} onClick={() => setCategory(category === c.category ? '' : c.category!)}>
              {c.label}{d && <em>{d.categories.find((x) => x.code === c.category)?.count ?? 0}</em>}
            </button>)}
      </div>
      <div className="cz-bie-head">
        <h2>Today’s opportunities</h2>
        {d && <span className="cz-muted">{d.newToday} new in the last 24 hours</span>}
        {!compact && d && !!d.countries.length && (
          <select className="cz-select cz-bie-country" aria-label="Country" value={country} onChange={(e) => setCountry(e.target.value)}>
            <option value="">All countries</option>
            {d.countries.map((c) => <option key={c.code} value={c.code}>{countryFlag(c.code)} {bieCountryName(c.code)} ({c.count})</option>)}
          </select>
        )}
        {compact && <Link href="/discover" className="cz-bie-more">See all <Icon name="arrow" size={14} /></Link>}
      </div>
      {r.error ? <ApiErrorView error={r.error} onRetry={r.reload} /> : !d ? <Skeleton height={compact ? 160 : 320} /> : !items?.length ? (
        <p className="cz-muted cz-bie-empty">No approved opportunities {category || country || term ? 'match this filter' : 'yet'} — official sources are read every morning and Unite approves what members see.</p>
      ) : (
        <div className="cz-bie-grid">{items.map((i) => <BieCard key={i.id} i={i} />)}</div>
      )}
      {!compact && d && (
        <details className="cz-bie-agents">
          <summary>COLLABIZ agents — {d.agents.filter((a) => a.active).length} of {d.agents.length} working</summary>
          <ul>{d.agents.map((a) => (
            <li key={a.code} data-active={a.active}>
              <strong>{a.name}</strong> <span className="cz-muted">{a.job}</span>
              <small>{a.note ?? a.sources.map((s) => `${s.name}${s.enabled ? '' : ' (off)'}`).join(', ')}</small>
            </li>
          ))}</ul>
          <p className="cz-muted" style={{ fontSize: 12 }}>Agents without an approved official source stay off rather than show made-up listings.</p>
        </details>
      )}
    </section>
  );
}
