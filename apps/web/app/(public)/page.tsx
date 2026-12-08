'use client';
import Link from 'next/link';
import { appBrand } from '@collabiz/types';
import { Icon, Skeleton, type IconName } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';
import { useBrandProducts } from '@/components/BrandChannels';
import { START_PATHS } from '@/components/StartPaths';
import { PmMarquee } from '@/components/Premium';

/** The whole idea in three steps. */
const STEPS: { icon: IconName; title: string; body: string }[] = [
  { icon: 'verify', title: 'Join free', body: 'Create your company profile and verify it once.' },
  { icon: 'opportunities', title: 'Find or bring business', body: 'Business deals, projects and Unite products — or register your own customer, protected.' },
  { icon: 'earnings', title: 'Get paid', body: 'Your commission is tracked until the customer pays.' },
];

/** One tile per reason people come. The four paths keep their keys and links (see StartPaths). */
const TILE: Record<string, { photo: string; dark?: boolean; title: string; line: string }> = {
  buy: { photo: 'energy-panel-roof', title: 'Buy from Unite.', line: 'Solar, cement, steel, property and courses.' },
  sell: { photo: 'trade-warehouse-team', dark: true, title: 'Sell Unite products.', line: 'Become a dealer, distributor, store or franchise.' },
  grow: { photo: 'team-startup', dark: true, title: 'Grow my business.', line: 'Find buyers, trade, barter and export — free.' },
  earn: { photo: 'finance-mobile', title: 'Earn as a partner.', line: 'Introduce customers. Your introduction is protected.' },
};

const TRUST: { icon: IconName; title: string; body: string }[] = [
  { icon: 'lock', title: 'Protected introductions', body: 'A sealed, time-stamped certificate for every customer you bring.' },
  { icon: 'verify', title: 'Verified businesses', body: 'KYC and KYB before the full network opens.' },
  { icon: 'earnings', title: 'Traceable commissions', body: 'Projected, eligible, earned, paid — every step on record.' },
  { icon: 'coins', title: 'Money is never held', body: 'COLLABIZ records payments. It never holds your funds.' },
];

interface DealsSummary {
  total: number; byType: { category: string; label: string; count: number }[];
  items: { id: string; title: string; summary: string; categoryLabel: string; city: string | null; region: string | null; source: string; sourceLabel: string; publisher: string | null }[];
}
const signInTo = (path: string) => `/login?next=${encodeURIComponent(path)}`;

/** Screen 001 — Public homepage, Apple style: one idea per screen. Deals, products and brands are live; no headline figures are invented. */
export default function HomePage() {
  const brands = useBrandProducts();
  const products = useQuery<{ slug: string; name: string; tagline: string }[]>('/public/products');
  const deals = useQuery<DealsSummary>('/public/business-deals?limit=6');
  const logos = (products.data ?? []).filter((p) => appBrand(p.slug)?.logo)
    .map((p) => ({ key: p.slug, href: `/businesses/${p.slug}`, name: p.name, logo: appBrand(p.slug)!.logo! }));
  const total = deals.data?.total ?? 0;
  return (
    <div data-screen="001" className="pm hm">
      {/* ---------- Hero ---------- */}
      <section className="hm-hero" aria-labelledby="hx-h">
        <div className="pm-wrap hm-hero-text">
          <p className="hm-kicker">COLLABIZ <span>by Unite Group</span></p>
          <h1 id="hx-h">Win more business, together.</h1>
          <p className="hm-lede">Find business. Team up with verified companies. Get paid. All in one place.</p>
          <div className="hm-ctas">
            <Link href="/signup" className="pm-btn pm-btn-glow">Join as a partner</Link>
            <Link href={signInTo('/collab')} className="pm-arrow" data-collab-cta>Collab with us<Icon name="next" size={15} /></Link>
          </div>
        </div>
        <div className="pm-wrap">
          <div className="hm-stage" aria-hidden>
            <img src="/photos/collab-hands.webp" alt="" fetchPriority="high" />
            <div className="hm-card hm-card-a"><span><Icon name="lock" size={16} /></span><div><strong>Introduction protected</strong><small>Sealed and time-stamped</small></div></div>
            <div className="hm-card hm-card-b"><small>Your commission</small><ol className="hm-ledger"><li>Projected</li><li>Eligible</li><li>Earned</li><li>Paid</li></ol></div>
            <div className="hm-card hm-card-c"><span><Icon name="users" size={16} /></span><div><strong>Board Room</strong><small>Negotiate live</small></div></div>
          </div>
        </div>
      </section>

      {/* ---------- Three steps ---------- */}
      <section className="pm-section hm-steps-sec" aria-labelledby="steps-h">
        <div className="pm-wrap">
          <div className="pm-head is-center" data-reveal><h2 id="steps-h">Simple. Three steps.</h2></div>
          <ol className="hm-steps">
            {STEPS.map((s, i) => (
              <li key={s.title} data-reveal>
                <span className="hm-num">{i + 1}</span>
                <span className="hm-ic"><Icon name={s.icon} size={22} /></span>
                <h3>{s.title}</h3>
                <p>{s.body}</p>
              </li>
            ))}
          </ol>
          <p className="hm-center" data-reveal><Link href="/how-it-works" className="pm-more">See how it works<Icon name="next" size={15} /></Link></p>
        </div>
      </section>

      {/* ---------- Four paths, as tiles ---------- */}
      <section className="hm-tiles-sec" aria-labelledby="paths-h" data-home-paths>
        <div className="pm-wrap">
          <div className="pm-head is-center" data-reveal><h2 id="paths-h">What would you like to do?</h2>
            <p className="pm-sub">Pick one to start. Everything works from one account.</p></div>
          <ul className="hm-tiles" aria-label="Ways to use COLLABIZ">
            {START_PATHS.map((p) => {
              const t = TILE[p.key];
              return (
                <li key={p.key} data-path={p.key} data-dark={t.dark || undefined} data-reveal>
                  <Link href={p.href}>
                    <small>{p.who}</small>
                    <h3>{t.title}</h3>
                    <p>{t.line}</p>
                    <span className="hm-tile-go">{p.cta}<Icon name="next" size={14} /></span>
                    <img src={`/photos/${t.photo}.webp`} alt="" loading="lazy" decoding="async" />
                  </Link>
                </li>
              );
            })}
          </ul>
        </div>
      </section>

      {/* ---------- Two ways to do business ---------- */}
      <section className="hm-duo-sec" aria-label="Business deals and Board Rooms">
        <div className="pm-wrap hm-duo">
          <Link href="/deals" className="hm-big is-dark" data-hero-deals data-reveal>
            <small>Business deals</small>
            <h3>Deals worth your time.</h3>
            <p>Franchises, dealerships and partnerships — checked by the Unite team.</p>
            <span className="hm-tile-go">Browse deals<Icon name="next" size={14} /></span>
            <img src="/photos/deal-handshake.webp" alt="" loading="lazy" decoding="async" />
          </Link>
          <Link href="/board-rooms" className="hm-big" data-hero-board-rooms data-reveal>
            <small>Board Rooms</small>
            <h3>Sit down. Close the deal.</h3>
            <p>Discuss and negotiate with the other side, then go live on video.</p>
            <span className="hm-tile-go">Open rooms<Icon name="next" size={14} /></span>
            <img src="/photos/team-boardroom.webp" alt="" loading="lazy" decoding="async" />
          </Link>
        </div>
      </section>

      {/* ---------- Live deals ---------- */}
      <section id="deals" className="pm-section pm-soft" aria-labelledby="deals-h" data-home-deals>
        <div className="pm-wrap">
          <div className="pm-head" data-reveal>
            <div>
              <h2 id="deals-h">{deals.data ? (total ? `${total} business ${total === 1 ? 'deal' : 'deals'} open now.` : 'Business deals, checked before they go live.') : 'Business deals open now.'}</h2>
              <p className="pm-sub">Every deal is checked by a person on the Unite team before it goes live. Open one to see its returns, risks and documents, then press Connect.</p>
            </div>
            <Link href="/deals" className="pm-more">See all business deals<Icon name="next" size={15} /></Link>
          </div>
          {!!deals.data?.byType.length && (
            <ul className="hm-types" aria-label="Deal types">
              {deals.data.byType.slice(0, 8).map((t) => <li key={t.category}><Link href={`/deals?category=${t.category}`}>{t.label} <span>{t.count}</span></Link></li>)}
            </ul>
          )}
          {deals.loading ? <div className="hm-deals"><Skeleton height={220} /><Skeleton height={220} /><Skeleton height={220} /></div>
            : deals.data?.items.length ? (
              <ul className="hm-deals">
                {deals.data.items.map((d) => (
                  <li key={d.id} className="hm-deal" data-deal={d.id}>
                    <small>{d.categoryLabel} · <em>{d.sourceLabel}</em></small>
                    <h3>{d.title}</h3>
                    <p>{d.summary}</p>
                    <span className="hm-where">{[d.city, d.region].filter(Boolean).join(', ') || 'Location on request'}{d.publisher ? ` · ${d.publisher}` : ''}</span>
                    <Link href={`/deals/${d.id}`} className="pm-more">View deal &amp; Connect<Icon name="next" size={14} /></Link>
                  </li>
                ))}
              </ul>
            ) : (
              <div className="hm-empty" data-reveal>New deals appear here as soon as the Unite team has checked them. Have one to offer? <Link href={signInTo('/business-offers/new')}>Post a deal</Link>.</div>
            )}
        </div>
      </section>

      {/* ---------- Unite businesses ---------- */}
      <section className="pm-section hm-logos-sec" aria-labelledby="biz-h">
        <div className="pm-wrap">
          <div className="pm-head is-center" data-reveal>
            <h2 id="biz-h">{products.data ? `${products.data.length} Unite businesses.` : 'Unite businesses.'} <span className="hm-grey">One account.</span></h2>
            <p className="pm-sub">Energy, property, commerce, jobs, learning and media — use them, sell them, grow with them.</p>
          </div>
        </div>
        <PmMarquee label="Unite businesses" items={[{ key: 'goeb5', href: '/go-eb5/apply', name: 'GO EB5', logo: '/brands/goeb5.png' }, ...logos]} />
        <p className="hm-center"><Link href="/businesses" className="pm-more">See all Unite businesses<Icon name="next" size={15} /></Link></p>
      </section>

      {/* ---------- Unite brand products ---------- */}
      <section className="pm-section pm-soft" aria-labelledby="brand-h" data-home-brands>
        <div className="pm-wrap hm-brand" data-reveal>
          <div>
            <p className="pm-eyebrow">New</p>
            <h2 id="brand-h">Sell Unite brand products.</h2>
            <p className="pm-sub">Made by established manufacturers under the Unite brand. Our matching agent tells you which product fits your business.</p>
            <p className="hm-brand-cta"><Link href="/partner-with-unite" className="pm-btn pm-btn-glow">Find my fit and apply</Link></p>
          </div>
          <ul className="hm-pills" aria-label="Unite brand products">
            {(brands.data?.items ?? []).map((x) => <li key={x.slug}><Link href={`/businesses/${x.slug}`}>{x.name}</Link></li>)}
          </ul>
        </div>
      </section>

      {/* ---------- Trust ---------- */}
      <section className="pm-section" aria-labelledby="trust-h">
        <div className="pm-wrap">
          <div className="pm-head is-center" data-reveal><h2 id="trust-h">Built on trust. <span className="hm-grey">Enforced, not promised.</span></h2></div>
          <ul className="hm-trust">{TRUST.map((x) => <li key={x.title} data-reveal><Icon name={x.icon} size={28} /><h3>{x.title}</h3><p>{x.body}</p></li>)}</ul>
        </div>
      </section>

      {/* ---------- Closing ---------- */}
      <section className="pm-section pm-last" aria-labelledby="cta-h">
        <div className="pm-wrap">
          <div className="pm-cta pm-dark" data-reveal>
            <h2 id="cta-h">Ready when you are.</h2>
            <p>Verification takes one sitting. Your first protected lead can follow the same day.</p>
            <div className="pm-ctas">
              <Link href="/signup" className="pm-btn pm-btn-glow">Join as a partner</Link>
              <Link href={signInTo('/collab')} className="pm-btn pm-btn-glass">Collab with us</Link>
            </div>
            <div className="hm-cta-links">
              <Link href="/club" className="pm-more">Join the Industry Club<Icon name="next" size={14} /></Link>
              <Link href="/rfq/new" className="pm-more">Submit a requirement<Icon name="next" size={14} /></Link>
            </div>
          </div>
          <p className="pm-note">Earnings are never guaranteed; commission becomes payable only on defined contractual triggers.</p>
        </div>
      </section>
    </div>
  );
}
