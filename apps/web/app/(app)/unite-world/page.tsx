'use client';
import Link from 'next/link';
import { ButtonLink, Icon, Skeleton } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { VentureMark } from '@/components/Ventures';
import { UNITE_APPS, UNITE_DIVISIONS, countLine, divisionSlugs, otherRows, visibleOf, type UniteRow } from '@/components/UniteWorld';
import { useQuery } from '@/lib/hooks';
import { MODULES, UNITE_GROUPS, type Module } from '@/lib/navigation';
import { MODULE_PHOTO } from '@/lib/photos';

type Row = UniteRow;

/** Public Unite Group pages that signed-in members can also browse. */
const EXPLORE: [string, string, string][] = [
  ['/businesses', 'Unite businesses (public pages)', 'What each business offers its customers'],
  ['/club', 'Industry Club', 'Products, power and member deals for industries'],
  ['/catalogue', 'Catalogue', 'Unite products and services'],
  ['/store', 'Store', 'Buy Unite products'],
  ['/group-companies', 'Group companies', 'Unite Group worldwide'],
  ['/success-stories', 'Success stories', 'Partners already working with Unite'],
];

/**
 * Unite World — a separate space for working with Unite Group: its businesses, products, energy, new ventures and club.
 * Outside it, COLLABIZ is the open network for any business. Earnings from both stay in COLLABIZ → Money.
 */
export default function UniteWorld() {
  const v = useQuery<Row[]>('/ventures');
  const byKey = Object.fromEntries(MODULES.map((m) => [m.key, m]));
  const rows = v.data ?? [];
  const open = rows.filter((r) => r.open);
  const mine = rows.filter((r) => r.myInterest && r.myInterest !== 'withdrawn');
  const others = otherRows(rows);
  const apps = visibleOf(UNITE_APPS, rows);
  const appsLive = apps.shown.filter((r) => r.featuresEnabled).length;
  return (
    <Screen page={{ key: 'unite-world', title: 'Unite World', access: 'partner' }} eyebrow="Unite Group"
      description="Work with Unite Group: sell its products, partner with its businesses, go solar, trade green power and start new ventures with Unite. Everything you earn here shows in COLLABIZ under Money.">
      <section className="cz-uw-hero" aria-labelledby="uw-h">
        <div>
          <h2 id="uw-h">One place for everything Unite</h2>
          <p>{v.data ? `${rows.length} Unite Group businesses · ${open.length} open to partners now${mine.length ? ` · you work with ${mine.length}` : ''}` : 'Unite Group businesses, products, energy and ventures'}</p>
          <div className="cz-row" style={{ gap: 10, flexWrap: 'wrap' }}>
            <ButtonLink href="/ventures">Browse Unite businesses</ButtonLink>
            <Link href="/dealer" className="cz-btn cz-uw-ghost">Sell Unite products</Link>
          </div>
        </div>
      </section>

      <section className="cz-features-group" aria-labelledby="uw-main">
        <h2 id="uw-main" className="v5-section-title">Unite Group businesses</h2>
        <ul className="cz-uw-tiles" data-testid="uw-divisions">
          {UNITE_DIVISIONS.map((d) => {
            const { shown, waiting } = visibleOf(divisionSlugs(d), rows);
            return (
              <li key={d.key}>
                <Link href={`/unite-world/b/${d.key}`} className="cz-uw-tile" data-testid="uw-division-tile" data-key={d.key}>
                  <img src={`/photos/${d.photo}.webp`} alt="" loading="lazy" />
                  <span><strong>{d.name}</strong><small>{d.tagline}</small>{v.data && <em>{countLine(shown, waiting)}</em>}</span>
                </Link>
              </li>
            );
          })}
          {others.length > 0 && (
            <li>
              <Link href="/unite-world/b/other" className="cz-uw-tile" data-testid="uw-division-tile" data-key="other">
                <img src="/photos/global-skyline.webp" alt="" loading="lazy" />
                <span><strong>Other</strong><small>More Unite Group businesses</small><em>{countLine(others, 0)}</em></span>
              </Link>
            </li>
          )}
        </ul>
        <Link href="/unite-world/apps" className="cz-uw-apps" data-testid="uw-apps-tile">
          <span className="cz-uw-apps-icons" aria-hidden>{apps.shown.slice(0, 6).map((a) => <VentureMark key={a.slug} name={a.name} sector={a.sector} slug={a.slug} size={34} />)}</span>
          <span><strong>Unite Apps</strong><small>Innovation apps from Unite Group, kept apart from the main businesses{v.data ? ` · ${apps.shown.length} apps, ${appsLive} live` : ''}</small></span>
          <Icon name="arrow" size={18} />
        </Link>
      </section>

      <section className="cz-features-group" aria-labelledby="uw-open">
        <h2 id="uw-open" className="v5-section-title">Open to partners now</h2>
        {v.error ? <p className="cz-muted">Unite businesses could not be loaded. <Link href="/ventures">Open the full list</Link>.</p>
          : !v.data ? <Skeleton height={90} />
          : !open.length ? <p className="cz-muted">No Unite business is open to partners yet. <Link href="/ventures">See all businesses</Link>.</p>
          : (
            <ul className="cz-uw-biz" data-testid="uw-open-businesses">
              {open.slice(0, 8).map((b) => (
                <li key={b.id}><Link href={`/ventures/${b.slug}`}><VentureMark name={b.name} sector={b.sector} slug={b.slug} /><span><strong>{b.name}</strong><small>{b.tagline}</small></span></Link></li>
              ))}
              {open.length > 8 && <li><Link href="/ventures" className="cz-uw-more">All {open.length} open businesses <Icon name="arrow" size={14} /></Link></li>}
            </ul>
          )}
      </section>

      {UNITE_GROUPS.map(([title, keys]) => (
        <section key={title} className="cz-features-group" aria-label={title}>
          <h2 className="v5-section-title">{title === 'Unite businesses' ? 'Unite tools' : title}</h2>
          <div className="cz-features-grid">
            {keys.map((k) => byKey[k] as Module).filter(Boolean).map((m) => (
              <article key={m.key} className="cz-feature-card" data-testid="uw-card">
                <img className="cz-uw-photo" src={`/photos/${MODULE_PHOTO[m.key] ?? 'global-skyline'}.webp`} alt="" loading="lazy" />
                <Link href={m.home} className="cz-feature-head"><span className="cz-feature-icon"><Icon name={m.icon} size={20} /></span>
                  <span><strong>{m.label}</strong>{m.brand && <small>{m.brand}</small>}</span></Link>
                <p>{m.desc}</p>
                {!!m.tabs?.length && <ul>{m.tabs.filter(([h]) => h !== m.home).slice(0, 4).map(([h, l]) => <li key={h}><Link href={h}>{l}</Link></li>)}</ul>}
              </article>
            ))}
          </div>
        </section>
      ))}

      <section className="cz-features-group" aria-labelledby="uw-explore">
        <h2 id="uw-explore" className="v5-section-title">Explore Unite Group</h2>
        <ul className="cz-uw-links">
          {EXPLORE.map(([href, label, desc]) => <li key={href}><Link href={href}><strong>{label}</strong><small>{desc}</small></Link></li>)}
        </ul>
      </section>

      <p className="cz-muted cz-uw-note"><Icon name="earnings" size={14} /> Commissions and payouts from Unite World are in <Link href="/earnings">COLLABIZ → Money → Earnings</Link>, together with everything else you earn.</p>
    </Screen>
  );
}
