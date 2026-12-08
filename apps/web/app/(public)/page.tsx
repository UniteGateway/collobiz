'use client';
import Link from 'next/link';
import { OFFER_CATEGORIES, SECTORS, appBrand, sectorName } from '@collabiz/types';
import { Icon, Skeleton, type IconName } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { useState } from 'react';
import { useBrandProducts } from '@/components/BrandChannels';
import { StartPaths } from '@/components/StartPaths';

const inrShort = (minor: number) => {
  const r = minor / 100;
  if (r >= 1e7) return `₹${(r / 1e7).toFixed(r >= 1e9 ? 0 : 1)} Cr`;
  if (r >= 1e5) return `₹${(r / 1e5).toFixed(1)} L`;
  return `₹${Math.round(r).toLocaleString('en-IN')}`;
};

/** Everything COLLABIZ does, as one grid. Big tiles carry a photo. */
const PLATFORM: { icon: IconName; title: string; text: string; href: string; photo?: string; wide?: boolean }[] = [
  { icon: 'leads', title: 'Protected leads & CRM', text: 'Register a customer with consent and evidence. A time-stamped certificate protects your introduction, and the deal runs in your own pipeline.', href: '/how-it-works', photo: 'team-success', wide: true },
  { icon: 'tenders', title: 'Teams & tenders', text: 'Form multi-company teams under NDA and bid together.', href: '/how-it-works' },
  { icon: 'projects', title: 'Projects & milestones', text: 'Evidence-backed milestones the client certifies.', href: '/how-it-works' },
  { icon: 'earnings', title: 'Commissions you can trace', text: 'Projected → eligible → earned → paid, on an append-only ledger.', href: '/how-it-works' },
  { icon: 'value', title: 'Unite Solar & Green Park', text: 'Rooftop, EPC and PPA quotes from a bill; renewable capacity meets industrial demand with landed-cost estimates.', href: '/businesses/sunite', photo: 'energy-wind-coast', wide: true },
  { icon: 'building', title: 'Property & industrial parks', text: 'Unite residential projects and industrial parks with RERA details, live availability and site-visit booking.', href: '/businesses/prodeal', photo: 'property-tower', wide: true },
  { icon: 'briefcase', title: 'Micro-contracts & capacity', text: 'Small fixed-price jobs and bookable idle capacity.', href: '/businesses/xpert' },
  { icon: 'trading', title: 'Business deals & XCHANGE', text: 'Franchises, dealerships, capacity — and barter or part-cash deals.', href: '/login?next=/business-offers' },
  { icon: 'verify', title: 'Proof passport', text: 'Verified delivery and payment history that buyers can check.', href: '/login?next=/proof' },
  { icon: 'bell', title: 'ACTION OS', text: 'One board for every follow-up, deadline and approval.', href: '/login?next=/action-os' },
  { icon: 'learning', title: 'Learning & certificates', text: 'Short courses with certificates partners can share.', href: '/businesses/unite-learning' },
];

const STEPS: { icon: IconName; title: string; body: string }[] = [
  { icon: 'verify', title: 'Join and verify', body: 'Create your company profile and complete KYC/KYB once.' },
  { icon: 'opportunities', title: 'Bring or find business', body: 'Register a protected lead or apply to opportunities that fit.' },
  { icon: 'teams', title: 'Collaborate and deliver', body: 'Team up, bid, sign and track milestones with evidence.' },
  { icon: 'earnings', title: 'Get paid transparently', body: 'Commission becomes earned when the customer pays.' },
];

const TRUST: { icon: IconName; title: string; body: string }[] = [
  { icon: 'lock', title: 'Introductions are protected', body: 'Sealed certificates and timed first reviews.' },
  { icon: 'verify', title: 'Partners are verified', body: 'KYC/KYB before the full network opens.' },
  { icon: 'contracts', title: 'Agreements that hold', body: 'Accepted proposals become contracts with second-person approval and both signatures.' },
  { icon: 'earnings', title: 'Money is never held', body: 'COLLABIZ records payments; it never holds funds.' },
  { icon: 'award', title: 'Reputation is earned', body: 'From verified delivery — it cannot be bought.' },
  { icon: 'eye', title: 'Matching is explainable', body: 'Every recommendation shows its reasons.' },
];

const ROUTES = [
  { key: 'A', title: 'Unite-owned business', body: 'Projects and supply published directly by Unite Group companies.' },
  { key: 'B', title: 'Partner-originated', body: 'You introduce the customer; your introduction stays protected.' },
  { key: 'C', title: 'Partner exchange', body: 'Opportunities Unite releases to verified partners, introducer credited.' },
  { key: 'D', title: 'Joint execution', body: 'Unite Group and partners deliver together under one contract.' },
];

/** "What can we build together?" — illustrative examples per resource (labelled as such on screen). */
const PICK: { key: string; icon: IconName; label: string; items: [string, string, string][] }[] = [
  { key: 'store', icon: 'building', label: 'a store', items: [['Dealership', 'Electrical & solar dealership', 'Stock, margins and territory'], ['Programme', 'Store partner programmes', 'Buyer enquiries and fulfilment'], ['Distribution', 'Regional distribution', 'Brands seeking local reach']] },
  { key: 'office', icon: 'users', label: 'an office & team', items: [['BPO contract', 'Customer-support team, IST hours', 'Seats, languages, SLAs'], ['Marketing work', 'Telecalling & lead generation', 'Fixed or per-lead fees'], ['Back-office', 'Data processing & accounts', 'Monthly contracts']] },
  { key: 'factory', icon: 'package', label: 'a factory', items: [['Manufacturing', 'Module-mounting fabrication', 'Annual volume contracts'], ['OEM', 'Private-label production', 'Brands without plants'], ['Idle capacity', 'Spare shifts, by the month', 'Barter or cash via XCHANGE']] },
  { key: 'skills', icon: 'award', label: 'skills & contacts', items: [['Consulting', 'Energy audit partners', 'Shared-fee assignments'], ['Introductions', 'Protected customer leads', 'Commission when the customer pays'], ['Representation', 'Country representation', 'For exporters entering India']] },
  { key: 'land', icon: 'map', label: 'land or space', items: [['Energy', 'Solar park & capacity', 'Lease or JV with developers'], ['Warehousing', 'Logistics & storage partners', 'Long-term leases'], ['Property JV', 'Development partnerships', 'Subject to title checks']] },
  { key: 'capital', icon: 'coins', label: 'capital to invest', items: [['Acquisition', 'Businesses for sale', 'Discovery; referral to EQUITY9'], ['Joint venture', 'Project JVs', 'Agreed contributions'], ['Energy', 'Group captive participation', 'Industrial power offtake']] },
];
const JOURNEY: [string, string][] = [
  ['What I have', 'Store, team, factory, land, skills, capital'], ['What I need', 'Customers, partners, contracts, supply'], ['Matches', 'Explained, resource-first'],
  ['Application', 'A private room per conversation'], ['Proposal', 'Scope, price, milestones, counters'], ['Agreement', 'Approved text, both sides sign'],
  ['Execution', 'Milestones certified with evidence'], ['Earnings', 'Invoiced, received, reconciled'],
];

interface DealsSummary {
  total: number; byType: { category: string; label: string; count: number }[];
  items: { id: string; title: string; summary: string; categoryLabel: string; city: string | null; region: string | null; source: string; sourceLabel: string; publisher: string | null }[];
}
/** Sign-in first, then straight back to the deal (where Connect is). */
const signInTo = (path: string) => `/login?next=${encodeURIComponent(path)}`;

/** Screen 001 — Public homepage. The featured listing, companies and products are live from the platform; no headline figures are shown. */
export default function HomePage() {
  const featured = useQuery<any[]>('/public/opportunities');
  const companies = useQuery<any[]>('/public/group-companies');
  const brands = useBrandProducts();
  const products = useQuery<{ slug: string; name: string; tagline: string }[]>('/public/products');
  const deals = useQuery<DealsSummary>('/public/business-deals?limit=6');
  const opp = (featured.data ?? [])[0];
  const [pick, setPick] = useState('office');
  const picked = PICK.find((x) => x.key === pick) ?? PICK[1];
  const logos = (products.data ?? []).filter((p) => appBrand(p.slug)?.logo).slice(0, 18);
  return (
    <div data-screen="001" className="cz-hx">
      {/* ---------- Hero: one message, one main action, one secondary ---------- */}
      <section className="cz-hx-hero cz-hv5" aria-labelledby="hx-h">
        <div className="cz-hv5-in">
          <div className="cz-hv5-text">
            <span className="cz-hx-kicker">The Unite-first B2B collaboration network</span>
            <h1 id="hx-h">Win more business, together.</h1>
            <p>COLLABIZ connects consultants, EPC contractors, traders, manufacturers and developers with Unite Group and with each other — with protected leads, verified partners and commissions you can trace from introduction to payment.</p>
            <div className="cz-hx-ctas">
              <Link href="/signup" className="cz-btn cz-btn-accent cz-btn-lg">Join as a partner<Icon name="arrow" size={17} /></Link>
              <Link href={signInTo('/collab')} className="cz-btn cz-btn-secondary cz-btn-lg" data-collab-cta>Collab with us</Link>
            </div>
            <ul className="cz-hv5-proof" aria-label="Why businesses trust COLLABIZ">
              <li><Icon name="verify" size={16} />Verified businesses</li>
              <li><Icon name="lock" size={16} />Protected introductions</li>
              <li><Icon name="earnings" size={16} />Traceable commissions</li>
            </ul>
          </div>
          <div className="cz-hv5-media" aria-hidden>
            <img src="/photos/collab-hands.webp" alt="" fetchPriority="high" />
          </div>
        </div>
      </section>

      {/* ---------- Four clear ways in ---------- */}
      <nav className="cz-hv5-paths" aria-label="Ways in">
        <Link href="/deals" data-hero-deals><span><Icon name="briefcase" size={20} /></span><strong>Business deals</strong><small>Franchises, dealerships and partnerships, checked by the Unite team</small><em>Browse deals <Icon name="arrow" size={14} /></em></Link>
        <Link href="/board-rooms" data-hero-board-rooms><span><Icon name="users" size={20} /></span><strong>Board Rooms</strong><small>Sit down with the other side to discuss and negotiate live</small><em>Open rooms <Icon name="arrow" size={14} /></em></Link>
        <Link href="/opportunities/public"><span><Icon name="opportunities" size={20} /></span><strong>Find work</strong><small>Projects, orders and requirements from verified buyers</small><em>See opportunities <Icon name="arrow" size={14} /></em></Link>
        <Link href="/partner-with-unite"><span><Icon name="store" size={20} /></span><strong>Sell Unite products</strong><small>Become a dealer and earn on every sale</small><em>Partner with Unite <Icon name="arrow" size={14} /></em></Link>
      </nav>

      {/* ---------- Business deals: the live count, newest deals and Connect ---------- */}
      <section id="deals" className="cz-hx-section" aria-labelledby="deals-h" data-home-deals>
        <div className="cz-hx-deals-head">
          <div className="cz-hx-head">
            <p className="cz-hx-eyebrow">Business deals</p>
            <h2 id="deals-h">{deals.data ? (deals.data.total ? `${deals.data.total} business ${deals.data.total === 1 ? 'deal' : 'deals'} open now.` : 'Business deals, checked before they go live.') : 'Business deals open now.'}</h2>
            <p className="cz-hx-sub">Franchises, dealerships, joint ventures, contracts, businesses for sale and more. The Unite team checks every deal before it goes live. Open any deal for its full dashboard: return chart, risk meter, protections, market study and documents. Like one? Press Connect to send an expression of interest.</p>
          </div>
          <Link href="/deals" className="cz-hx-btn cz-hx-btn-dark">See all business deals<Icon name="arrow" size={16} /></Link>
        </div>
        {!!deals.data?.byType.length && (
          <ul className="cz-hx-deal-types" aria-label="Deal types">
            {deals.data.byType.slice(0, 10).map((t) => <li key={t.category}><Link className="cz-chip" href={`/deals?category=${t.category}`}>{t.label} · {t.count}</Link></li>)}
          </ul>
        )}
        {deals.loading ? <div className="cz-hx-deals"><Skeleton height={180} /><Skeleton height={180} /><Skeleton height={180} /></div>
          : !!deals.data?.items.length && (
            <ul className="cz-hx-deals">
              {deals.data.items.map((d) => (
                <li key={d.id} className="cz-hx-deal" data-deal={d.id}>
                  <div className="cz-hx-deal-tags"><span>{d.categoryLabel}</span><em>{d.sourceLabel}</em></div>
                  <h3>{d.title}</h3>
                  <small>{[d.city, d.region].filter(Boolean).join(', ') || 'Location on request'}{d.publisher ? ` · ${d.publisher}` : ''}</small>
                  <p>{d.summary}</p>
                  <Link href={`/deals/${d.id}`} className="cz-hx-btn cz-hx-btn-green">View deal &amp; Connect<Icon name="arrow" size={15} /></Link>
                </li>
              ))}
            </ul>
          )}
        <ol className="cz-hx-deal-flow" aria-label="How deals get onto the list">
          {[['Unite team adds deals', 'Unite Group and partner deals entered by hand.'], ['AI agent finds deals', 'It reads approved public pages and drafts deals, each with its source link.'],
            ['Members post their own', 'Franchises, capacity, contracts and more.'], ['Unite team approves', 'Nothing goes live until a person has checked it.']].map(([t, x], i) => (
            <li key={t}><span>{i + 1}</span><div><strong>{t}</strong><small>{x}</small></div></li>
          ))}
        </ol>
      </section>

      {/* ---------- What COLLABIZ is ---------- */}
      <section className="cz-hx-section cz-hx-intro" aria-labelledby="intro-h">
        <p className="cz-hx-eyebrow">What is COLLABIZ</p>
        <h2 id="intro-h">One place to find business, work together and get paid.</h2>
        <p className="cz-hx-lede">Unite Group publishes its demand here first — solar, infrastructure, property, trade and services. Verified businesses bring their own customers, form teams for bigger work, and every introduction, milestone and commission is recorded from start to finish.</p>
        <div className="cz-hx-pillars">
          {[
            { icon: 'opportunities' as IconName, t: 'Find business', d: 'Unite Group opportunities, business deals, tenders and Unite products to sell.' },
            { icon: 'teams' as IconName, t: 'Work together', d: 'Teams, consortiums, micro-contracts, capacity sharing and barter between businesses.' },
            { icon: 'earnings' as IconName, t: 'Get paid', d: 'Protected introductions and a commission ledger that pays when the customer pays.' },
          ].map((p) => <article key={p.t}><span><Icon name={p.icon} size={22} /></span><h3>{p.t}</h3><p>{p.d}</p></article>)}
        </div>
      </section>

      {/* ---------- Four clear paths ---------- */}
      <section className="cz-hx-section" aria-labelledby="paths-h" data-home-paths>
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">Choose your path</p><h2 id="paths-h">What would you like to do?</h2>
          <p className="cz-hx-sub">Four ways in. Choose the one that fits you — everything works from one account.</p></div>
        <StartPaths />
      </section>

      {/* ---------- Three ways in ---------- */}
      <section className="cz-hx-section" aria-labelledby="ways-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">Get started</p><h2 id="ways-h">Three ways in. One network behind them.</h2></div>
        <div className="cz-hx-ways">
          {[
            { tag: 'Collab', title: 'Resource-first matching', text: 'Describe what you have and need once. COLLABIZ matches you with business deals, Unite programmes and other businesses — and tells you why.', href: '/login?next=/collab', cta: 'Start a Collab', photo: 'team-desk' },
            { tag: 'Business deals', title: 'A marketplace both sides publish to', text: `Partnerships, franchises, dealerships, EPC contracts, idle capacity and businesses for sale across ${OFFER_CATEGORIES.length} categories — checked before they go live.`, href: '/login?next=/business-offers', cta: 'Explore offers', photo: 'deal-handshake' },
            { tag: 'Unite Green Park', title: 'Renewable energy marketplace', text: 'Solar, wind, hybrid and storage capacity meets industrial demand — with delivered-cost estimates and a staged deal room.', href: '/login?next=/energy', cta: 'Enter the marketplace', photo: 'energy-wind-solar' },
          ].map((w) => (
            <article key={w.tag} className="cz-hx-way">
              <img src={`/photos/${w.photo}.webp`} alt="" aria-hidden loading="lazy" />
              <div><span>{w.tag}</span><h3>{w.title}</h3><p>{w.text}</p><Link href={w.href}>{w.cta}<Icon name="arrow" size={15} /></Link></div>
            </article>
          ))}
        </div>
      </section>

      {/* ---------- What can we build together? ---------- */}
      <section className="cz-hx-section" aria-labelledby="pick-h" data-home-pick>
        <div className="cz-hx-pick">
          <div>
            <p className="cz-hx-eyebrow">Start with what you have</p>
            <h2 id="pick-h">What can we build together?</h2>
            <p className="cz-hx-sub">Pick what your business already has. COLLABIZ matches it with offers, Unite programmes and other businesses that need it.</p>
            <div className="cz-hx-pick-chips" role="radiogroup" aria-label="I have">
              {PICK.map((x) => <button key={x.key} type="button" role="radio" aria-checked={pick === x.key} onClick={() => setPick(x.key)}><Icon name={x.icon} size={16} />{x.label}</button>)}
            </div>
          </div>
          <div className="cz-hx-pick-list" aria-live="polite">
            <span>You could be matched with</span>
            <ul>{picked.items.map(([tag, title, sub]) => <li key={title}><em>{tag}</em><strong>{title}</strong><small>{sub}</small></li>)}</ul>
            <p className="cz-hx-pick-note">Illustrative. Real matches come from live, verified listings and approved programmes.</p>
          </div>
        </div>
      </section>

      {/* ---------- The journey ---------- */}
      <section className="cz-hx-section" aria-labelledby="journey-h" data-home-journey>
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">The journey</p><h2 id="journey-h">From what you have to what you earn — in one place.</h2></div>
        <ol className="cz-hx-journey">{JOURNEY.map(([t, d], i) => <li key={t}><span>{String(i + 1).padStart(2, '0')}</span><strong>{t}</strong><small>{d}</small></li>)}</ol>
      </section>

      {/* ---------- Everything in one place ---------- */}
      <section className="cz-hx-section" aria-labelledby="platform-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">The platform</p><h2 id="platform-h">Everything your business needs, in one place.</h2>
          <p className="cz-hx-sub">Every capability below is built into COLLABIZ and works with the others — the same customer, team and ledger from first call to final payment.</p></div>
        <ul className="cz-hx-bento">
          {PLATFORM.map((x) => (
            <li key={x.title} className={x.wide ? 'is-wide' : undefined}>
              <Link href={x.href}>
                {x.photo && <img src={`/photos/${x.photo}.webp`} alt="" aria-hidden loading="lazy" />}
                <span className="cz-hx-bento-ic"><Icon name={x.icon} size={20} /></span>
                <h3>{x.title}</h3>
                <p>{x.text}</p>
              </Link>
            </li>
          ))}
        </ul>
      </section>

      {/* ---------- Unite products ---------- */}
      <section className="cz-hx-section cz-hx-products" aria-labelledby="prod-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">Unite Group products</p><h2 id="prod-h">{products.data ? `${products.data.length} Unite businesses to use, sell and grow.` : 'Unite businesses to use, sell and grow.'}</h2>
          <p className="cz-hx-sub">Energy, property, commerce, jobs, learning, media and mobility — each with its own page, connected to COLLABIZ.</p></div>
        <ul className="cz-hx-logos" aria-label="Unite products">
          <li><Link href="/go-eb5/apply" aria-label="GO EB5"><img src="/brands/goeb5.png" alt="" /></Link></li>
          {logos.map((p) => <li key={p.slug}><Link href={`/businesses/${p.slug}`} aria-label={p.name}><img src={appBrand(p.slug)!.logo} alt="" loading="lazy" /></Link></li>)}
        </ul>
        <div className="cz-hx-center"><Link href="/businesses" className="cz-hx-btn cz-hx-btn-dark">See all Unite products<Icon name="arrow" size={16} /></Link></div>
      </section>

      {/* ---------- Unite brand products: become a channel partner ---------- */}
      <section className="cz-hx-section" aria-labelledby="brand-h" data-home-brands>
        <div className="cz-hx-head">
          <p className="cz-hx-eyebrow">New · Unite brand products</p>
          <h2 id="brand-h">Sell Unite brand products.</h2>
          <p className="cz-hx-sub">Made by established manufacturers under the Unite brand. Become a distributor, dealer, store or franchise — our matching agent tells you which product fits your business.</p>
        </div>
        <div className="cz-board-why" style={{ marginBottom: 16 }}>
          {(brands.data?.items ?? []).map((x) => <Link key={x.slug} className="cz-chip" href={`/businesses/${x.slug}`}>{x.name}</Link>)}
        </div>
        <div className="cz-hx-ctas"><Link href="/partner-with-unite" className="cz-hx-btn cz-hx-btn-light cz-hx-btn-dark">Find my fit and apply<Icon name="arrow" size={16} /></Link></div>
      </section>

      {/* ---------- Featured + how it works ---------- */}
      <section className="cz-hx-section" aria-labelledby="how-h">
        <div className="cz-hx-split">
          <div>
            <p className="cz-hx-eyebrow">How it works</p>
            <h2 id="how-h">From introduction to payment.</h2>
            <ol className="cz-hx-steps">{STEPS.map((st, i) => (
              <li key={st.title}><span className="cz-hx-step-n">{i + 1}</span><div><h3>{st.title}</h3><p>{st.body}</p></div></li>
            ))}</ol>
          </div>
          <aside className="cz-hx-feature" aria-label="Featured opportunity">
            <img src="/photos/build-engineers.webp" alt="" aria-hidden loading="lazy" />
            <div className="cz-hx-feature-card">
              <span className="cz-hx-chip">Featured opportunity · live</span>
              {opp ? <>
                <h3>{opp.title}</h3>
                <p>{sectorName(opp.sector)} · {[opp.city, opp.region?.replace('IN-', '')].filter(Boolean).join(', ')}</p>
                <dl>
                  <div><dt>Indicative value</dt><dd>{opp.estimatedValue ? inrShort(opp.estimatedValue) : 'On request'}</dd></div>
                  <div><dt>Closes</dt><dd>{opp.deadline ? new Date(opp.deadline).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' }) : 'Rolling'}</dd></div>
                  <div><dt>Published by</dt><dd>{opp.publisher ?? 'Unite Group'}</dd></div>
                </dl>
                <Link href="/opportunities/public">All open opportunities<Icon name="arrow" size={15} /></Link>
              </> : <><Skeleton height={22} /><Skeleton height={60} style={{ marginTop: 12 }} /></>}
            </div>
          </aside>
        </div>
      </section>

      {/* ---------- Trust ---------- */}
      <section className="cz-hx-section cz-hx-dark" aria-labelledby="trust-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">Built for trust</p><h2 id="trust-h">Enforced by the platform, not promised.</h2></div>
        <ul className="cz-hx-trust">{TRUST.map((x) => <li key={x.title}><Icon name={x.icon} size={22} /><h3>{x.title}</h3><p>{x.body}</p></li>)}</ul>
        <div className="cz-hx-center"><Link href="/how-it-works" className="cz-hx-btn cz-hx-btn-light">See the full model<Icon name="arrow" size={16} /></Link></div>
      </section>

      {/* ---------- Routes ---------- */}
      <section className="cz-hx-section" aria-labelledby="routes-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">The Unite-first hybrid model</p><h2 id="routes-h">Four ways business flows.</h2></div>
        <ul className="cz-hx-routes">{ROUTES.map((r) => <li key={r.key}><span>{r.key}</span><h3>{r.title}</h3><p>{r.body}</p></li>)}</ul>
      </section>

      {/* ---------- Industries ---------- */}
      <section className="cz-hx-section" aria-labelledby="ind-h">
        <div className="cz-hx-head"><p className="cz-hx-eyebrow">Industries</p><h2 id="ind-h">Built for the businesses that build India.</h2></div>
        <ul className="cz-hx-ind">
          {[['Solar & renewable energy', 'Rooftop, EPC, PPA, BESS and open access', 'energy-wind-sunset'], ['EPC & infrastructure', 'Tenders, consortiums and milestone billing', 'build-excavator'],
            ['Trade & logistics', 'RFQs, exports, barter and part-cash deals', 'trade-port'], ['Manufacturing', 'Capacity sharing, supply and procurement', 'industry-engineer'],
            ['Real estate', 'Property sales, franchise outlets and industrial parks', 'property-tower'], ['Consulting & services', 'Advisory teams, BPO and professional services', 'team-meeting']].map(([t, d, ph]) => (
            <li key={t}><img src={`/photos/${ph}.webp`} alt="" aria-hidden loading="lazy" /><div><h3>{t}</h3><p>{d}</p></div></li>
          ))}
        </ul>
      </section>

      {/* ---------- Sectors & companies ---------- */}
      <section className="cz-hx-section" aria-label="Sectors and Unite Group companies">
        <div className="cz-hx-split cz-hx-split-even">
          <div className="cz-hx-panel">
            <p className="cz-hx-eyebrow">Sectors</p>
            <h2>Where partners are winning work.</h2>
            <ul className="cz-hx-sectors">{SECTORS.map((sec) => (
              <li key={sec.code}><Link href={`/opportunities/public?sector=${sec.code}`} data-priority={sec.priority || undefined}>{sec.name}</Link></li>
            ))}</ul>
          </div>
          <div className="cz-hx-panel">
            <p className="cz-hx-eyebrow">Unite Group</p>
            <h2>Companies you can work with.</h2>
            <ul className="cz-hx-companies">
              {(companies.data ?? []).slice(0, 6).map((c) => (
                <li key={c.id}><span aria-hidden>{(c.brandName ?? '?').slice(0, 1)}</span><div><strong>{c.brandName}</strong><small>{(c.sectors ?? []).slice(0, 3).map(sectorName).join(' · ')}{c.city ? ` · ${c.city}` : ''}</small></div></li>
              ))}
              {companies.loading && [0, 1, 2].map((i) => <li key={i}><Skeleton height={40} /></li>)}
            </ul>
            <Link href="/group-companies" className="cz-hx-more">All Unite Group companies<Icon name="arrow" size={15} /></Link>
          </div>
        </div>
      </section>

      {/* ---------- Closing CTA ---------- */}
      <section className="cz-hx-cta" aria-labelledby="cta-h">
        <img src="/photos/collab-overhead.webp" alt="" aria-hidden loading="lazy" />
        <div>
          <h2 id="cta-h">Bring your capability to the network.</h2>
          <p>Verification takes one sitting. Your first protected lead can follow the same day.</p>
          <div className="cz-hx-ctas">
            <Link href="/signup" className="cz-hx-btn cz-hx-btn-light">Join as a partner</Link>
            <Link href={signInTo('/collab')} className="cz-hx-btn cz-hx-btn-glass">Collab with us</Link>
            <Link href="/club" className="cz-hx-btn cz-hx-btn-glass">Join the Industry Club</Link>
            <Link href="/rfq/new" className="cz-hx-btn cz-hx-btn-glass">Submit a requirement</Link>
          </div>
        </div>
      </section>
      <p className="cz-hx-note">Earnings are never guaranteed; commission becomes payable only on defined contractual triggers.</p>
    </div>
  );
}
