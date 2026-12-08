'use client';
import Link from 'next/link';
import { SECTORS, appBrand, sectorName } from '@collabiz/types';
import { Icon, Skeleton, type IconName } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { useState } from 'react';
import { useBrandProducts } from '@/components/BrandChannels';
import { StartPaths } from '@/components/StartPaths';
import { PmEyebrow, PmGlow, PmMarquee, PmMesh } from '@/components/Premium';

const inrShort = (minor: number) => {
  const r = minor / 100;
  if (r >= 1e7) return `₹${(r / 1e7).toFixed(r >= 1e9 ? 0 : 1)} Cr`;
  if (r >= 1e5) return `₹${(r / 1e5).toFixed(1)} L`;
  return `₹${Math.round(r).toLocaleString('en-IN')}`;
};

/** Everything COLLABIZ does, as one bento grid. `size` sets the tile: big (2×2), wide (2×1) or a single cell. */
const PLATFORM: { icon: IconName; title: string; text: string; href: string; photo?: string; size?: 'big' | 'wide' }[] = [
  { icon: 'leads', title: 'Protected leads & CRM', text: 'Register a customer with consent and evidence. A time-stamped certificate protects your introduction, and the deal runs in your own pipeline.', href: '/how-it-works', photo: 'team-success', size: 'big' },
  { icon: 'tenders', title: 'Teams & tenders', text: 'Form multi-company teams under NDA and bid together.', href: '/how-it-works' },
  { icon: 'projects', title: 'Projects & milestones', text: 'Evidence-backed milestones the client certifies.', href: '/how-it-works' },
  { icon: 'value', title: 'Unite Solar & Green Park', text: 'Rooftop, EPC and PPA quotes from a bill; renewable capacity meets industrial demand.', href: '/businesses/sunite', photo: 'energy-wind-coast', size: 'wide' },
  { icon: 'earnings', title: 'Commissions you can trace', text: 'Projected → eligible → earned → paid, on an append-only ledger.', href: '/how-it-works' },
  { icon: 'trading', title: 'Business deals & XCHANGE', text: 'Franchises, dealerships, capacity — and barter or part-cash deals.', href: '/deals' },
  { icon: 'building', title: 'Property & industrial parks', text: 'RERA details, live availability and site-visit booking.', href: '/businesses/prodeal', photo: 'property-tower', size: 'wide' },
  { icon: 'verify', title: 'Proof passport', text: 'Verified delivery and payment history buyers can check.', href: '/login?next=/proof' },
  { icon: 'bell', title: 'ACTION OS', text: 'One board for every follow-up, deadline and approval.', href: '/login?next=/action-os' },
  { icon: 'briefcase', title: 'Micro-contracts & capacity', text: 'Small fixed-price jobs and bookable idle capacity.', href: '/businesses/xpert' },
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
  { icon: 'contracts', title: 'Agreements that hold', body: 'Second-person approval and both signatures.' },
  { icon: 'earnings', title: 'Money is never held', body: 'COLLABIZ records payments; it never holds funds.' },
  { icon: 'award', title: 'Reputation is earned', body: 'From verified delivery — it cannot be bought.' },
  { icon: 'eye', title: 'Matching is explainable', body: 'Every recommendation shows its reasons.' },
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
const INDUSTRIES: [string, string, string][] = [
  ['Solar & renewable energy', 'Rooftop, EPC, PPA, BESS and open access', 'energy-wind-sunset'], ['EPC & infrastructure', 'Tenders, consortiums and milestone billing', 'build-excavator'],
  ['Trade & logistics', 'RFQs, exports, barter and part-cash deals', 'trade-port'], ['Manufacturing', 'Capacity sharing, supply and procurement', 'industry-engineer'],
  ['Real estate', 'Property sales, franchise outlets and industrial parks', 'property-tower'], ['Consulting & services', 'Advisory teams, BPO and professional services', 'team-meeting'],
];

interface DealsSummary {
  total: number; byType: { category: string; label: string; count: number }[];
  items: { id: string; title: string; summary: string; categoryLabel: string; city: string | null; region: string | null; source: string; sourceLabel: string; publisher: string | null }[];
}
/** Sign-in first, then straight back to the deal (where Connect is). */
const signInTo = (path: string) => `/login?next=${encodeURIComponent(path)}`;

/** Section heading: eyebrow pill, headline and a short line under it. */
function Head({ eyebrow, id, title, sub, tone, children }: { eyebrow: string; id: string; title: React.ReactNode; sub?: React.ReactNode; tone?: 'green' | 'gold' | 'blue'; children?: React.ReactNode }) {
  return (
    <div className="pm-head" data-reveal>
      <div><PmEyebrow tone={tone}>{eyebrow}</PmEyebrow><h2 id={id}>{title}</h2>{sub && <p className="pm-sub">{sub}</p>}</div>
      {children}
    </div>
  );
}

/** Screen 001 — Public homepage. Deals, opportunities, companies and products are live from the platform; no headline figures are shown. */
export default function HomePage() {
  const featured = useQuery<any[]>('/public/opportunities');
  const companies = useQuery<any[]>('/public/group-companies');
  const brands = useBrandProducts();
  const products = useQuery<{ slug: string; name: string; tagline: string }[]>('/public/products');
  const deals = useQuery<DealsSummary>('/public/business-deals?limit=6');
  const opp = (featured.data ?? [])[0];
  const [pick, setPick] = useState('office');
  const picked = PICK.find((x) => x.key === pick) ?? PICK[1];
  const logos = (products.data ?? []).filter((p) => appBrand(p.slug)?.logo)
    .map((p) => ({ key: p.slug, href: `/businesses/${p.slug}`, name: p.name, logo: appBrand(p.slug)!.logo! }));
  return (
    <div data-screen="001" className="pm">
      {/* ---------- Hero ---------- */}
      <section className="pm-home-hero pm-dark" aria-labelledby="hx-h">
        <PmMesh />
        <div className="pm-wrap pm-home-hero-in">
          <div className="pm-home-copy">
            <PmEyebrow>The Unite-first B2B collaboration network</PmEyebrow>
            <h1 id="hx-h">Win more business, <PmGlow>together.</PmGlow></h1>
            <p className="pm-lede">COLLABIZ connects consultants, EPC contractors, traders, manufacturers and developers with Unite Group and with each other — with protected leads, verified partners and commissions you can trace from introduction to payment.</p>
            <div className="pm-ctas">
              <Link href="/signup" className="pm-btn pm-btn-glow">Join as a partner<Icon name="arrow" size={17} /></Link>
              <Link href={signInTo('/collab')} className="pm-btn pm-btn-glass" data-collab-cta>Collab with us</Link>
            </div>
            <ul className="pm-proof" aria-label="Why businesses trust COLLABIZ">
              <li><Icon name="verify" size={16} />Verified businesses</li>
              <li><Icon name="lock" size={16} />Protected introductions</li>
              <li><Icon name="earnings" size={16} />Traceable commissions</li>
            </ul>
          </div>
          <div className="pm-home-visual" aria-hidden>
            <div className="pm-orbit" />
            <div className="pm-photo"><img src="/photos/collab-hands.webp" alt="" fetchPriority="high" /></div>
            <div className="pm-float pm-float-a"><span><Icon name="lock" size={16} /></span><div><strong>Introduction protected</strong><small>Sealed, time-stamped certificate</small></div></div>
            <div className="pm-float pm-float-b">
              <small>Commission, step by step</small>
              <ol className="pm-ledger"><li>Projected</li><li>Eligible</li><li>Earned</li><li>Paid</li></ol>
            </div>
            <div className="pm-float pm-float-c"><span><Icon name="users" size={16} /></span><div><strong>Board Room</strong><small>Discuss and negotiate live</small></div></div>
          </div>
        </div>

        {/* Four clear ways in */}
        <nav className="pm-wrap pm-doors" aria-label="Ways in">
          <Link href="/deals" data-hero-deals><span><Icon name="briefcase" size={20} /></span><strong>Business deals</strong><small>Franchises, dealerships and partnerships, checked by the Unite team</small><em>Browse deals <Icon name="arrow" size={14} /></em></Link>
          <Link href="/board-rooms" data-hero-board-rooms><span><Icon name="users" size={20} /></span><strong>Board Rooms</strong><small>Sit down with the other side to discuss and negotiate live</small><em>Open rooms <Icon name="arrow" size={14} /></em></Link>
          <Link href="/opportunities/public"><span><Icon name="opportunities" size={20} /></span><strong>Find work</strong><small>Projects, orders and requirements from verified buyers</small><em>See opportunities <Icon name="arrow" size={14} /></em></Link>
          <Link href="/partner-with-unite"><span><Icon name="store" size={20} /></span><strong>Sell Unite products</strong><small>Become a dealer and earn on every sale</small><em>Partner with Unite <Icon name="arrow" size={14} /></em></Link>
        </nav>

        {/* Unite businesses, gliding */}
        <div className="pm-wrap pm-logos">
          <p>{products.data ? `${products.data.length} Unite businesses to use, sell and grow` : 'Unite businesses to use, sell and grow'} · <Link href="/businesses">See all</Link></p>
        </div>
        <PmMarquee label="Unite businesses" items={[{ key: 'goeb5', href: '/go-eb5/apply', name: 'GO EB5', logo: '/brands/goeb5.png' }, ...logos]} />
      </section>

      {/* ---------- Business deals ---------- */}
      <section id="deals" className="pm-section pm-light" aria-labelledby="deals-h" data-home-deals>
        <div className="pm-wrap">
          <Head eyebrow="Business deals" id="deals-h" tone="green"
            title={deals.data ? (deals.data.total ? `${deals.data.total} business ${deals.data.total === 1 ? 'deal' : 'deals'} open now.` : 'Business deals, checked before they go live.') : 'Business deals open now.'}
            sub="Franchises, dealerships, joint ventures, contracts, businesses for sale and more. Every deal is checked by the Unite team and opens to a full dashboard: return chart, risk meter, protections, market study and documents.">
            <Link href="/deals" className="pm-btn pm-btn-ink">See all business deals<Icon name="arrow" size={16} /></Link>
          </Head>
          {!!deals.data?.byType.length && (
            <ul className="pm-chips" aria-label="Deal types">
              {deals.data.byType.slice(0, 10).map((t) => <li key={t.category}><Link href={`/deals?category=${t.category}`}>{t.label}<span>{t.count}</span></Link></li>)}
            </ul>
          )}
          {deals.loading ? <div className="pm-deals"><Skeleton height={220} /><Skeleton height={220} /><Skeleton height={220} /></div>
            : !!deals.data?.items.length && (
              <ul className="pm-deals">
                {deals.data.items.map((d) => (
                  <li key={d.id} className="pm-deal" data-deal={d.id} data-reveal>
                    <div className="pm-deal-tags"><span>{d.categoryLabel}</span><em>{d.sourceLabel}</em></div>
                    <h3>{d.title}</h3>
                    <small><Icon name="map" size={13} />{[d.city, d.region].filter(Boolean).join(', ') || 'Location on request'}{d.publisher ? ` · ${d.publisher}` : ''}</small>
                    <p>{d.summary}</p>
                    <Link href={`/deals/${d.id}`} className="pm-deal-go">View deal &amp; Connect<Icon name="arrow" size={15} /></Link>
                  </li>
                ))}
              </ul>
            )}
          <ol className="pm-flow" aria-label="How deals get onto the list" data-reveal>
            {[['Unite team adds deals', 'Unite Group and partner deals entered by hand.'], ['AI agent finds deals', 'It reads approved public pages and drafts deals, each with its source link.'],
              ['Members post their own', 'Franchises, capacity, contracts and more.'], ['Unite team approves', 'Nothing goes live until a person has checked it.']].map(([t, x], i) => (
              <li key={t}><span>{i + 1}</span><strong>{t}</strong><small>{x}</small></li>
            ))}
          </ol>
        </div>
      </section>

      {/* ---------- The platform, as a bento grid ---------- */}
      <section className="pm-section pm-dark" aria-labelledby="platform-h">
        <PmMesh />
        <div className="pm-wrap">
          <Head eyebrow="One platform" id="platform-h" tone="blue" title={<>Find business. Work together. <PmGlow>Get paid.</PmGlow></>}
            sub="Unite Group publishes its demand here first — solar, infrastructure, property, trade and services. Every capability below works with the others: the same customer, team and ledger from first call to final payment." />
          <ul className="pm-bento">
            {PLATFORM.map((x) => (
              <li key={x.title} data-size={x.size} data-reveal>
                <Link href={x.href}>
                  {x.photo && <img src={`/photos/${x.photo}.webp`} alt="" aria-hidden loading="lazy" />}
                  <span className="pm-ic"><Icon name={x.icon} size={20} /></span>
                  <h3>{x.title}</h3>
                  <p>{x.text}</p>
                </Link>
              </li>
            ))}
          </ul>
        </div>
      </section>

      {/* ---------- Four paths ---------- */}
      <section className="pm-section pm-light" aria-labelledby="paths-h" data-home-paths>
        <div className="pm-wrap">
          <Head eyebrow="Choose your path" id="paths-h" title="What would you like to do?" sub="Four ways in. Choose the one that fits you — everything works from one account." />
          <div className="pm-paths" data-reveal><StartPaths /></div>
        </div>
      </section>

      {/* ---------- What can we build together? ---------- */}
      <section className="pm-section pm-soft" aria-labelledby="pick-h" data-home-pick>
        <div className="pm-wrap pm-pick">
          <div data-reveal>
            <PmEyebrow tone="green">Start with what you have</PmEyebrow>
            <h2 id="pick-h">What can we build together?</h2>
            <p className="pm-sub">Pick what your business already has. COLLABIZ matches it with offers, Unite programmes and other businesses that need it.</p>
            <div className="pm-pick-chips" role="radiogroup" aria-label="I have">
              {PICK.map((x) => <button key={x.key} type="button" role="radio" aria-checked={pick === x.key} onClick={() => setPick(x.key)}><Icon name={x.icon} size={16} />{x.label}</button>)}
            </div>
          </div>
          <div className="pm-pick-card" aria-live="polite" data-reveal>
            <span>You could be matched with</span>
            <ul key={pick}>{picked.items.map(([tag, title, sub]) => <li key={title}><em>{tag}</em><strong>{title}</strong><small>{sub}</small></li>)}</ul>
            <p>Illustrative. Real matches come from live, verified listings and approved programmes.</p>
          </div>
        </div>
      </section>

      {/* ---------- Journey + how it works ---------- */}
      <section className="pm-section pm-dark" aria-labelledby="journey-h" data-home-journey>
        <PmMesh />
        <div className="pm-wrap">
          <Head eyebrow="The journey" id="journey-h" tone="green" title={<>From what you have to <PmGlow>what you earn.</PmGlow></>} sub="Eight steps, one place. Every step is recorded with identity, consent, timestamps and approvals." />
          <ol className="pm-journey" data-reveal>{JOURNEY.map(([t, d], i) => <li key={t}><span>{String(i + 1).padStart(2, '0')}</span><strong>{t}</strong><small>{d}</small></li>)}</ol>
          <div className="pm-how">
            <div data-reveal>
              <h3 id="how-h" className="pm-h3">From introduction to payment.</h3>
              <ol className="pm-steps">{STEPS.map((st, i) => (
                <li key={st.title}><span><Icon name={st.icon} size={18} /></span><div><strong>{i + 1}. {st.title}</strong><p>{st.body}</p></div></li>
              ))}</ol>
            </div>
            <aside className="pm-featured" aria-label="Featured opportunity" data-reveal>
              <img src="/photos/build-engineers.webp" alt="" aria-hidden loading="lazy" />
              <div>
                <span className="pm-live"><i aria-hidden />Featured opportunity · live</span>
                {opp ? <>
                  <h3>{opp.title}</h3>
                  <p>{sectorName(opp.sector)} · {[opp.city, opp.region?.replace('IN-', '')].filter(Boolean).join(', ')}</p>
                  <dl>
                    <div><dt>Indicative value</dt><dd>{opp.estimatedValue ? inrShort(opp.estimatedValue) : 'On request'}</dd></div>
                    <div><dt>Closes</dt><dd>{opp.deadline ? new Date(opp.deadline).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' }) : 'Rolling'}</dd></div>
                    <div><dt>Published by</dt><dd>{opp.publisher ?? 'Unite Group'}</dd></div>
                  </dl>
                  <Link href="/opportunities/public">All open opportunities<Icon name="arrow" size={15} /></Link>
                </> : featured.loading ? <><Skeleton height={22} /><Skeleton height={60} style={{ marginTop: 12 }} /></>
                  : <><h3>New opportunities every week.</h3><Link href="/opportunities/public">See open opportunities<Icon name="arrow" size={15} /></Link></>}
              </div>
            </aside>
          </div>
        </div>
      </section>

      {/* ---------- Trust ---------- */}
      <section className="pm-section pm-light" aria-labelledby="trust-h">
        <div className="pm-wrap">
          <Head eyebrow="Built for trust" id="trust-h" tone="blue" title="Enforced by the platform, not promised.">
            <Link href="/how-it-works" className="pm-btn pm-btn-ink">See the full model<Icon name="arrow" size={16} /></Link>
          </Head>
          <ul className="pm-trust">{TRUST.map((x) => <li key={x.title} data-reveal><span><Icon name={x.icon} size={22} /></span><h3>{x.title}</h3><p>{x.body}</p></li>)}</ul>
        </div>
      </section>

      {/* ---------- Unite brand products ---------- */}
      <section className="pm-section pm-soft" aria-labelledby="brand-h" data-home-brands>
        <div className="pm-wrap pm-brandband" data-reveal>
          <div>
            <PmEyebrow tone="gold">New · Unite brand products</PmEyebrow>
            <h2 id="brand-h">Sell Unite brand products.</h2>
            <p className="pm-sub">Made by established manufacturers under the Unite brand. Become a distributor, dealer, store or franchise — our matching agent tells you which product fits your business.</p>
            <div className="pm-ctas"><Link href="/partner-with-unite" className="pm-btn pm-btn-ink">Find my fit and apply<Icon name="arrow" size={16} /></Link></div>
          </div>
          <ul className="pm-tags" aria-label="Unite brand products">
            {(brands.data?.items ?? []).map((x) => <li key={x.slug}><Link href={`/businesses/${x.slug}`}>{x.name}</Link></li>)}
          </ul>
        </div>
      </section>

      {/* ---------- Industries ---------- */}
      <section className="pm-section pm-light" aria-labelledby="ind-h">
        <div className="pm-wrap">
          <Head eyebrow="Industries" id="ind-h" tone="green" title="Built for the businesses that build India." />
          <ul className="pm-ind">
            {INDUSTRIES.map(([t, d, ph]) => (
              <li key={t} data-reveal><img src={`/photos/${ph}.webp`} alt="" aria-hidden loading="lazy" /><div><h3>{t}</h3><p>{d}</p></div></li>
            ))}
          </ul>
          <div className="pm-duo">
            <div className="pm-panel" data-reveal>
              <PmEyebrow>Sectors</PmEyebrow>
              <h3 className="pm-h3">Where partners are winning work.</h3>
              <ul className="pm-tags">{SECTORS.map((sec) => (
                <li key={sec.code}><Link href={`/opportunities/public?sector=${sec.code}`} data-priority={sec.priority || undefined}>{sec.name}</Link></li>
              ))}</ul>
            </div>
            <div className="pm-panel" data-reveal>
              <PmEyebrow>Unite Group</PmEyebrow>
              <h3 className="pm-h3">Companies you can work with.</h3>
              <ul className="pm-companies">
                {(companies.data ?? []).slice(0, 6).map((c) => (
                  <li key={c.id}><span aria-hidden>{(c.brandName ?? '?').slice(0, 1)}</span><div><strong>{c.brandName}</strong><small>{(c.sectors ?? []).slice(0, 3).map(sectorName).join(' · ')}{c.city ? ` · ${c.city}` : ''}</small></div></li>
                ))}
                {companies.loading && [0, 1, 2].map((i) => <li key={i}><Skeleton height={40} /></li>)}
              </ul>
              <Link href="/group-companies" className="pm-more">All Unite Group companies<Icon name="arrow" size={15} /></Link>
            </div>
          </div>
        </div>
      </section>

      {/* ---------- Closing CTA ---------- */}
      <section className="pm-section pm-light pm-last" aria-labelledby="cta-h">
        <div className="pm-wrap">
          <div className="pm-cta pm-dark" data-reveal>
            <PmMesh />
            <h2 id="cta-h">Bring your capability <PmGlow>to the network.</PmGlow></h2>
            <p>Verification takes one sitting. Your first protected lead can follow the same day.</p>
            <div className="pm-ctas">
              <Link href="/signup" className="pm-btn pm-btn-glow">Join as a partner<Icon name="arrow" size={17} /></Link>
              <Link href={signInTo('/collab')} className="pm-btn pm-btn-glass">Collab with us</Link>
              <Link href="/club" className="pm-btn pm-btn-glass">Join the Industry Club</Link>
              <Link href="/rfq/new" className="pm-btn pm-btn-glass">Submit a requirement</Link>
            </div>
          </div>
          <p className="pm-note">Earnings are never guaranteed; commission becomes payable only on defined contractual triggers.</p>
        </div>
      </section>
    </div>
  );
}
