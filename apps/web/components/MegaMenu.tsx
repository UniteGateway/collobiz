'use client';
/**
 * Full-width mega menus with photo and logo thumbnails, used before sign-in (public header) and after sign-in (the bar
 * under the app header). Every link points to a page that exists; photos are the bundled royalty-free set
 * (public/photos, see CREDITS.md) and logos are the Unite brand marks in public/brands.
 * Desktop: hover or click opens a panel across the full width; Esc closes. Phones: an accordion in the menu drawer.
 */
import React, { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';

export interface MegaLink { href: string; label: string; desc?: string; thumb?: string }
export interface MegaMenuDef { key: string; label: string; feature: { href: string; title: string; text: string; image: string; cta: string }; columns: { title: string; links: MegaLink[] }[]; more?: MegaLink[] }

/** Photo name → /photos/<name>.webp; brand logos and other paths are used as given. */
const img = (t: string) => (t.startsWith('/') ? t : `/photos/${t}.webp`);
const isLogo = (t?: string) => !!t && t.startsWith('/brands/');
const biz = (slug: string, label: string, desc: string): MegaLink => ({ href: `/businesses/${slug}`, label, desc, thumb: `/brands/${slug}.png` });

/** Public site (before sign-in). */
export const PUBLIC_MENUS: MegaMenuDef[] = [
  {
    key: 'deals', label: 'Business deals',
    feature: { href: '/deals', title: 'Business deals, checked before they go live', text: 'Franchises, dealerships, partnerships and contracts, each with its return chart, risk meter and documents.', image: 'deal-handshake', cta: 'See all business deals' },
    columns: [
      { title: 'Deals', links: [
        { href: '/deals', label: 'Business deals', desc: 'Browse by category, then Connect', thumb: 'deal-handshake' },
        { href: '/board-rooms', label: 'Board Rooms', desc: 'Discuss and negotiate live', thumb: 'team-boardroom' },
        { href: '/business-offers/new', label: 'Post a deal', desc: 'Offer yours to verified businesses', thumb: 'deal-signing' },
      ] },
      { title: 'Find work', links: [
        { href: '/opportunities/public', label: 'Opportunities', desc: 'Projects and requirements', thumb: 'build-engineers' },
        { href: '/rfq/new', label: 'Post a requirement', desc: 'Get quotes from verified partners', thumb: 'person-laptop' },
      ] },
      { title: 'Buy', links: [
        { href: '/catalogue', label: 'Catalogue', desc: 'Products and services', thumb: 'trade-warehouse' },
        { href: '/store', label: 'Store', desc: 'Unite products online', thumb: 'unieco-tableware-range' },
        { href: '/store/offers', label: 'Store offers', desc: 'Current promotions', thumb: 'unieco-packs' },
      ] },
    ],
    more: [{ href: '/go-eb5/apply', label: 'GO EB5 (US investor programme)' }, { href: '/group-companies', label: 'International businesses' }],
  },
  {
    key: 'businesses', label: 'Unite World',
    feature: { href: '/businesses', title: 'Every Unite business in one place', text: 'Main businesses, apps and products — buy, sell or partner with any of them.', image: 'energy-wind-solar', cta: 'Browse all businesses' },
    columns: [
      { title: 'Main businesses', links: [biz('unite-powertek', 'Unite Powertek', 'Power and energy engineering products'), { href: '/businesses/unite-biofix', label: 'Unite Biofix', desc: 'Bio-CNG and green hydrogen', thumb: 'energy-wind-sunset' },
        biz('elwin', 'Elwin', 'Electric mobility and charging'), biz('unitif', 'UNITIF', 'Industrial and energy parks'), biz('solar-village-mission', 'Solar Village Mission', 'Solar for villages'), biz('roofz', 'ROOFZ', 'The rooftop economy')] },
      { title: 'Unite Apps', links: [biz('bizo', 'BIZO', 'Business intelligence'), biz('leaddna', 'LeadDNA', 'AI opportunity discovery'), biz('sunx', 'SunX', 'Solar enquiries for homes'), biz('nano-bazar', 'Nano Bazar', 'Storefronts for local shops'),
        biz('ev-saathi', 'EV Saathi', 'Vehicle owners and drivers'), biz('u-meet', 'U meet', 'Online meetings')] },
      { title: 'Products & property', links: [{ href: '/businesses/unite-cement', label: 'Unite Cement', desc: 'Cement under the Unite brand', thumb: 'build-site-team' }, biz('sunora-paints', 'Sunora Paints', 'Paints under the Unite brand'),
        biz('unieco', 'UNIECO', 'Eco tableware from rice husk'), biz('prodeal', 'ProDeal', 'Discounted property and bidding'), biz('real-bricks', 'Real Bricks', 'Buy, sell, rent and develop property')] },
    ],
    more: [{ href: '/group-companies', label: 'Unite Group companies' }, { href: '/catalogue', label: 'Catalogue' }, { href: '/store', label: 'Store' }, { href: '/businesses', label: 'All businesses' }],
  },
  {
    key: 'partner', label: 'Partner & earn',
    feature: { href: '/partner-with-unite', title: 'Sell Unite products and earn', text: 'Become a verified partner: protected introductions, transparent commissions and payouts on signed triggers.', image: 'team-handshake', cta: 'Sell Unite products' },
    columns: [
      { title: 'Start here', links: [
        { href: '/start', label: 'Get started', desc: 'Choose your path in two minutes', thumb: 'team-startup' },
        { href: '/partner-with-unite', label: 'Sell Unite products', desc: 'Dealer and channel partner programme', thumb: 'deal-handshake' },
        { href: '/join', label: 'Grow my business', desc: 'Join as any industry', thumb: 'industry-engineer' },
      ] },
      { title: 'Membership', links: [
        { href: '/membership', label: 'Membership plans', desc: 'Free, verified and certified levels', thumb: 'team-success' },
        { href: '/how-it-works', label: 'How earning works', desc: 'Leads, protection and commissions', thumb: 'finance-analysis' },
        { href: '/signup', label: 'Create a free account', desc: 'Verify and start in minutes', thumb: 'person-laptop' },
      ] },
      { title: 'Proof', links: [
        { href: '/success-stories', label: 'Success stories', desc: 'Partners already earning', thumb: 'team-boardroom' },
        { href: '/locations', label: 'Partner locations', desc: 'Find a partner near you', thumb: 'global-city' },
        { href: '/verify-certificate', label: 'Verify a certificate', desc: 'Check a partner’s credentials', thumb: 'deal-signing' },
      ] },
    ],
  },
  {
    key: 'club', label: 'Industry Club',
    feature: { href: '/club', title: 'Unite Industry Club', text: 'OEM products, green power and member deals for manufacturers and industries.', image: 'industry-worker', cta: 'Explore the club' },
    columns: [
      { title: 'Clubs', links: [
        { href: '/club', label: 'Industry Club', desc: 'Products, power and agreements', thumb: 'industry-engineer' },
        { href: '/unite-club', label: 'Unite Club', desc: 'Member communities', thumb: 'team-meeting' },
        { href: '/join', label: 'Join as an industry', desc: 'Membership for your sector', thumb: 'build-engineers' },
      ] },
      { title: 'Energy for industry', links: [
        { href: '/join', label: 'Buy green power', desc: 'Open access and captive solar', thumb: 'energy-wind-solar' },
        { href: '/businesses/unite-powertek', label: 'Power products', desc: 'Inverters, panels, storage', thumb: 'energy-control-room' },
        { href: '/businesses/sungate', label: 'Factory rooftop solar', desc: 'Commercial and industrial solar', thumb: 'energy-rooftop-install' },
      ] },
      { title: 'Rules', links: [
        { href: '/club/terms', label: 'Club terms', desc: 'How membership works', thumb: 'deal-signing' },
        { href: '/club/legal', label: 'Legal documents', desc: 'Agreements and policies', thumb: 'finance-report' },
      ] },
    ],
  },
  {
    key: 'company', label: 'Company',
    feature: { href: '/about', title: 'About Unite Group', text: 'The Unite-first B2B collaboration network behind COLLABIZ.', image: 'team-boardroom', cta: 'About us' },
    columns: [
      { title: 'Unite Group', links: [
        { href: '/about', label: 'About', desc: 'Who we are', thumb: 'office-loft' },
        { href: '/group-companies', label: 'Group companies', desc: 'Every Unite company', thumb: 'global-skyline' },
        { href: '/how-it-works', label: 'How it works', desc: 'From lead to payout', thumb: 'collab-overhead' },
      ] },
      { title: 'Help', links: [
        { href: '/support/contact', label: 'Contact & FAQs', desc: 'Talk to the Unite team', thumb: 'team-desk' },
        { href: '/locations', label: 'Locations', desc: 'Offices and partners', thumb: 'global-city' },
        { href: '/success-stories', label: 'Success stories', desc: 'Results from partners', thumb: 'team-success' },
      ] },
    ],
  },
];

function Thumb({ t }: { t?: string }) {
  if (!t) return <span className="cz-mm-thumb is-blank" aria-hidden />
  return <span className={`cz-mm-thumb${isLogo(t) ? ' is-logo' : ''}`} aria-hidden><img src={img(t)} alt="" loading="lazy" decoding="async" /></span>
}

function Panel({ m, id, onPick }: { m: MegaMenuDef; id: string; onPick: () => void }) {
  return (
    <div className="cz-mm-panel" id={id} role="region" aria-label={`${m.label} menu`} data-mega-panel={m.key}>
      <div className="cz-mm-inner">
        <Link href={m.feature.href} className="cz-mm-feature" onClick={onPick}>
          <img src={img(m.feature.image)} alt="" loading="lazy" decoding="async" />
          <span className="cz-mm-feature-text"><strong>{m.feature.title}</strong><span>{m.feature.text}</span><em>{m.feature.cta} →</em></span>
        </Link>
        <div className="cz-mm-cols" style={{ ['--cols' as string]: m.columns.length }}>
          {m.columns.map((c, i) => (
            <div key={i} className="cz-mm-col">
              {c.title ? <h3>{c.title}</h3> : <h3 aria-hidden>&nbsp;</h3>}
              <ul>{c.links.map((l) => (
                <li key={l.href + l.label}><Link href={l.href} onClick={onPick} className="cz-mm-link"><Thumb t={l.thumb} /><span><strong>{l.label}</strong>{l.desc && <small>{l.desc}</small>}</span></Link></li>
              ))}</ul>
            </div>
          ))}
        </div>
      </div>
      {m.more?.length ? <div className="cz-mm-more"><div className="cz-mm-inner-row">{m.more.map((l) => <Link key={l.href} href={l.href} onClick={onPick}>{l.label}</Link>)}</div></div> : null}
    </div>
  )
}

/** Desktop row of mega-menu triggers. The panel spans the full width of the nearest positioned ancestor (the header / bar). */
export function MegaNav({ menus, label = 'Primary' }: { menus: MegaMenuDef[]; label?: string }) {
  const [open, setOpen] = useState<string | null>(null)
  const path = usePathname()
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined)
  const root = useRef<HTMLDivElement>(null)
  useEffect(() => { setOpen(null) }, [path])
  useEffect(() => {
    if (!open) return
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') { const k = open; setOpen(null); root.current?.querySelector<HTMLButtonElement>(`[data-mega="${k}"]`)?.focus() } }
    const click = (e: MouseEvent) => { if (root.current && !root.current.contains(e.target as Node)) setOpen(null) }
    document.addEventListener('keydown', key); document.addEventListener('mousedown', click)
    return () => { document.removeEventListener('keydown', key); document.removeEventListener('mousedown', click) }
  }, [open])
  // A click on a menu that hover just opened keeps it open; a second click closes it.
  const by = useRef<'hover' | 'click'>('hover')
  const hover = (k: string | null, ms: number) => { clearTimeout(timer.current); timer.current = setTimeout(() => { by.current = 'hover'; setOpen(k) }, ms) }
  const click = (k: string) => { clearTimeout(timer.current); if (open === k && by.current === 'click') setOpen(null); else { by.current = 'click'; setOpen(k) } }
  const active = (m: MegaMenuDef) => [m.feature.href, ...m.columns.flatMap((c) => c.links.map((l) => l.href))].some((h) => h !== '/' && (path === h || path?.startsWith(h + '/')))
  // Only one menu is marked current, even when a page is listed under two menus.
  const activeKey = menus.find(active)?.key
  return (
    <div className="cz-mm" ref={root} onMouseLeave={() => hover(null, 180)}>
      <nav aria-label={label} className="cz-mm-nav">
        {menus.map((m) => (
          <button key={m.key} type="button" className="cz-mm-trigger" data-mega={m.key} aria-expanded={open === m.key} aria-controls={`mm-${m.key.replace(/\W/g, '')}`}
            data-active={m.key === activeKey || undefined} onClick={() => click(m.key)} onMouseEnter={() => hover(m.key, open ? 0 : 120)}>
            {m.label}<svg viewBox="0 0 12 12" width="10" height="10" aria-hidden><path d="M2 4l4 4 4-4" fill="none" stroke="currentColor" strokeWidth="1.6" /></svg>
          </button>
        ))}
      </nav>
      {menus.map((m) => open === m.key && <Panel key={m.key} m={m} id={`mm-${m.key.replace(/\W/g, '')}`} onPick={() => setOpen(null)} />)}
      {open && <div className="cz-mm-scrim" aria-hidden onClick={() => setOpen(null)} onMouseEnter={() => hover(null, 200)} />}
    </div>
  )
}

/** Phone / tablet: the same menus as an accordion with thumbnails. */
export function MegaAccordion({ menus }: { menus: MegaMenuDef[] }) {
  return (
    <div className="cz-mma">
      {menus.map((m) => (
        <details key={m.key} className="cz-mma-group">
          <summary>{m.label}</summary>
          <Link href={m.feature.href} className="cz-mma-feature"><img src={img(m.feature.image)} alt="" loading="lazy" /><span>{m.feature.cta} →</span></Link>
          <ul>{m.columns.flatMap((c) => c.links).map((l) => <li key={l.href + l.label}><Link href={l.href} className="cz-mm-link"><Thumb t={l.thumb} /><span><strong>{l.label}</strong>{l.desc && <small>{l.desc}</small>}</span></Link></li>)}</ul>
        </details>
      ))}
    </div>
  )
}
