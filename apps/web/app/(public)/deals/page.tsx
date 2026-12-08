'use client';
import { Suspense, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { Icon, Skeleton } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { RISK_DOT, rupees } from '@/components/DealRoom';
import { PmGlow, PmHero } from '@/components/Premium';

interface Item {
  id: string; code: string; title: string; summary: string; category: string; categoryLabel: string; side: string; sectorName: string; city: string | null; region: string | null;
  source: string; sourceLabel: string; publisher: string | null; verified: boolean; unite: boolean; investment: number | null; paybackMonth: number | null;
  risk: { score: number; band: 'lower' | 'medium' | 'higher'; label: string }; documents: number; cover: string | null; publishedAt: string | null; expiresOn: string;
}
interface Page { total: number; byType: { category: string; label: string; count: number }[]; items: Item[] }

function DealCard({ d }: { d: Item }) {
  return (
    <li className="cz-dl-card" data-deal-card={d.id}>
      <div className="cz-dl-cover">
        {d.cover && <img src={`/api${d.cover}`} alt="" loading="lazy" />}
        <div className="cz-dr-pills"><span className="cz-dr-pill">{d.categoryLabel}</span>{d.verified && <span className="cz-dr-pill ok"><Icon name="verify" size={13} />{d.unite ? 'Unite Group' : 'Verified'}</span>}</div>
      </div>
      <div className="cz-dl-body">
        <h3><Link href={`/deals/${d.id}`}>{d.title}</Link></h3>
        <small>{[[d.city, d.region].filter(Boolean).join(', ') || 'Location on request', d.publisher].filter(Boolean).join(' · ')}</small>
        <p>{d.summary}</p>
        <div className="cz-dl-meta">
          <div><span>Investment</span><strong>{d.investment ? rupees(d.investment) : 'On request'}</strong></div>
          <div><span>Payback</span><strong>{d.paybackMonth ? `${d.paybackMonth} months` : '—'}</strong></div>
          <div><span>Risk</span><strong className="cz-dl-risk" style={{ padding: 0 }}><i style={{ width: 8, height: 8, borderRadius: '50%', background: RISK_DOT[d.risk.band], display: 'inline-block' }} />{d.risk.label.replace(' risk', '')}</strong></div>
        </div>
      </div>
    </li>
  );
}

function Deals() {
  const sp = useSearchParams(); const router = useRouter();
  const category = sp.get('category') ?? ''; const q = sp.get('q') ?? '';
  const [term, setTerm] = useState(q);
  const all = useQuery<Page>('/public/deals');
  const page = useQuery<Page>(category || q ? '/public/deals' : null, { ...(category ? { category } : {}), ...(q ? { q } : {}) });
  const data = category || q ? page : all;
  const go = (c: string, query = q) => { const u = new URLSearchParams(); if (c) u.set('category', c); if (query) u.set('q', query); router.push(`/deals${u.toString() ? `?${u}` : ''}`); };
  const types = all.data?.byType ?? [];
  const current = types.find((t) => t.category === category);
  const groups = types.map((t) => ({ ...t, items: (data.data?.items ?? []).filter((i) => i.category === t.category) })).filter((g) => g.items.length);
  return (
    <div className="cz-dr pm-page" data-deals-page>
      <PmHero eyebrow="Business deals" id="deals-h1" title={all.data?.total ? <>{all.data.total} business {all.data.total === 1 ? 'deal' : 'deals'} <PmGlow>open now</PmGlow></> : <>Business deals, <PmGlow>checked before they go live</PmGlow></>}
        lead="Franchises, dealerships, joint ventures, contracts and more, checked by the Unite team before they go live. Open any deal for its dashboard: return chart, risk meter, protections, market study, documents and expert advice.">
        <form className="pm-search" role="search" onSubmit={(e) => { e.preventDefault(); go(category, term.trim()); }}>
          <input aria-label="Search business deals" placeholder="Search by business, product or place" value={term} onChange={(e) => setTerm(e.target.value)} />
          <button type="submit">Search</button>
        </form>
        <ul className="pm-hero-facts" aria-label="Every deal has">
          <li><Icon name="verify" size={15} />Checked by the Unite team</li><li><Icon name="trend" size={15} />Return chart &amp; risk meter</li><li><Icon name="lock" size={15} />Protections &amp; documents</li>
        </ul>
      </PmHero>
      <div className="cz-dr-wrap">
        <div className="cz-dl-layout">
          <nav className="cz-dl-cats" aria-label="Deal categories" data-deal-categories>
            <h2>Categories</h2>
            <Link href={q ? `/deals?q=${encodeURIComponent(q)}` : '/deals'} aria-current={!category ? 'page' : undefined}>All deals <span>{all.data?.total ?? ''}</span></Link>
            {types.map((t) => <Link key={t.category} href={`/deals?category=${t.category}${q ? `&q=${encodeURIComponent(q)}` : ''}`} aria-current={category === t.category ? 'page' : undefined}>{t.label} <span>{t.count}</span></Link>)}
          </nav>
          <div>
            {q && <p className="cz-muted" style={{ marginTop: 0 }}>Results for “{q}” · <Link href={category ? `/deals?category=${category}` : '/deals'} onClick={() => setTerm('')}>Clear search</Link></p>}
            {data.loading ? <ul className="cz-dl-cards">{[0, 1, 2].map((i) => <li key={i}><Skeleton height={320} /></li>)}</ul>
              : data.error ? <div className="cz-dr-empty">The deals could not be loaded. <button type="button" className="cz-link" onClick={data.reload}>Try again</button></div>
              : !data.data?.items.length ? (
                <div className="cz-dr-empty" data-deals-empty>
                  <strong>{q || category ? 'No deals match.' : 'No deals are open right now.'}</strong> The Unite team adds new deals as they are checked. Have one to offer? <Link href="/login?next=/business-offers/new">Post a deal</Link> or <Link href="/login?next=/collab">Collab with us</Link>.
                </div>
              ) : category ? (
                <section className="cz-dl-group" aria-labelledby="g-h">
                  <header><h2 id="g-h">{current?.label ?? 'Deals'}</h2><span className="cz-muted">{data.data.items.length} open</span></header>
                  <ul className="cz-dl-cards">{data.data.items.map((d) => <DealCard key={d.id} d={d} />)}</ul>
                </section>
              ) : groups.map((g) => (
                <section key={g.category} className="cz-dl-group" aria-labelledby={`g-${g.category}`} data-deal-group={g.category}>
                  <header><h2 id={`g-${g.category}`}>{g.label}</h2><Link href={`/deals?category=${g.category}`}>See all {g.count} <Icon name="arrow" size={14} /></Link></header>
                  <ul className="cz-dl-cards">{g.items.slice(0, 6).map((d) => <DealCard key={d.id} d={d} />)}</ul>
                </section>
              ))}
          </div>
        </div>
      </div>
    </div>
  );
}

/** Business deals: every live deal, by category. */
export default function DealsPage() {
  return <Suspense fallback={<div className="cz-dr"><div className="cz-dr-wrap" style={{ paddingTop: 40 }}><Skeleton height={300} /></div></div>}><Deals /></Suspense>;
}
