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
import { MODULES, NAV_GROUPS, UNITE_GROUPS, UNITE_WORLD_HOME } from '@/lib/navigation';
import { MODULE_PHOTO } from '@/lib/photos';

export interface MegaLink { href: string; label: string; desc?: string; thumb?: string }
export interface MegaMenuDef { key: string; label: string; feature: { href: string; title: string; text: string; image: string; cta: string }; columns: { title: string; links: MegaLink[] }[]; more?: MegaLink[] }

/** Photo name → /photos/<name>.webp; brand logos and other paths are used as given. */
const img = (t: string) => (t.startsWith('/') ? t : `/photos/${t}.webp`);
const isLogo = (t?: string) => !!t && t.startsWith('/brands/');
const biz = (slug: string, label: string, desc: string): MegaLink => ({ href: `/businesses/${slug}`, label, desc, thumb: `/brands/${slug}.png` });

/** Public site (before sign-in). */
export const PUBLIC_MENUS: MegaMenuDef[] = [
  {
    key: 'businesses', label: 'Unite World',
    feature: { href: '/businesses', title: 'Every Unite business in one place', text: 'Energy, property, commerce, learning and media — buy, sell or partner with any of them.', image: 'energy-wind-solar', cta: 'Browse all businesses' },
    columns: [
      { title: 'Energy & solar', links: [biz('sunx', 'SunX', 'Rooftop solar for homes'), biz('sungate', 'SUNGATE', 'Solar for businesses'), biz('roofz', 'ROOFZ', 'Roofs and rooftop solar'), biz('unite-powertek', 'Unite Powertek', 'Power and solar products'), biz('ev-saathi', 'EV Saathi', 'Electric mobility'), biz('solar-village-mission', 'Solar Village Mission', 'Solar for villages')] },
      { title: 'Commerce & money', links: [biz('bizo', 'BIZO', 'Business operating app'), biz('nano-bazar', 'Nano Bazar', 'Neighbourhood commerce'), biz('prizo', 'Prizo', 'Rewards and offers'), biz('prodeal', 'ProDeal', 'Business deals'), biz('99offers', '99offers', 'Deals marketplace'), biz('zuppo', 'ZUPPO', 'Delivery and logistics')] },
      { title: 'Life, learning & media', links: [biz('unite-learning', 'Unite Learning', 'Courses and skills'), biz('ai-teacher', 'AI Teacher', 'AI tutoring'), biz('u-meet', 'U meet', 'Meetings and events'), biz('vidplay', 'VidPlay', 'Video platform'), biz('real-bricks', 'Real Bricks', 'Property'), biz('withme', 'WithMe', 'Community app')] },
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
    key: 'market', label: 'Opportunities & trade',
    feature: { href: '/opportunities/public', title: 'Open opportunities', text: 'Projects, tenders and requirements from Unite and verified businesses.', image: 'build-site-team', cta: 'See opportunities' },
    columns: [
      { title: 'Find work', links: [
        { href: '/opportunities/public', label: 'Opportunities', desc: 'Projects and requirements', thumb: 'build-engineers' },
        { href: '/rfq/new', label: 'Post a requirement', desc: 'Get quotes from verified partners', thumb: 'person-laptop' },
      ] },
      { title: 'Buy', links: [
        { href: '/catalogue', label: 'Catalogue', desc: 'Products and services', thumb: 'trade-warehouse' },
        { href: '/store', label: 'Store', desc: 'Unite products online', thumb: 'unieco-tableware-range' },
        { href: '/store/offers', label: 'Store offers', desc: 'Current promotions', thumb: 'unieco-packs' },
      ] },
      { title: 'Global', links: [
        { href: '/go-eb5/apply', label: 'GO EB5', desc: 'US investor programme enquiry', thumb: 'global-skyline' },
        { href: '/group-companies', label: 'International businesses', desc: 'Unite Group worldwide', thumb: 'trade-ship' },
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

/** Signed-in menus, built from the partner modules (same grouping as the sidebar). */
const GROUP_FEATURE: Record<string, MegaMenuDef['feature']> = {
  'Find work': { href: '/marketplace', title: 'Find work', text: 'Opportunities, tenders, offers, protected leads and referral commissions.', image: 'team-laptop', cta: 'Browse opportunities' },
  'My deals': { href: '/collab', title: 'My deals', text: 'Collaborations, teams, projects, small jobs, capacity and trade.', image: 'collab-hands', cta: 'Start a collaboration' },
  Money: { href: '/earnings', title: 'Your money', text: 'Earnings, payouts, invoices, proof of work and investments.', image: 'finance-charts', cta: 'Open earnings' },
  Network: { href: '/community', title: 'Your network', text: 'Community, global markets and learning.', image: 'team-startup', cta: 'Open community' },
};
export function appMenus(): MegaMenuDef[] {
  const byKey = Object.fromEntries(MODULES.map((m) => [m.key, m]))
  const link = (k: string): MegaLink | null => {
    const m = byKey[k]; if (!m) return null
    return { href: m.home, label: m.label, desc: m.brand ? `${m.brand} · ${m.desc ?? ''}` : m.desc, thumb: MODULE_PHOTO[k] ?? 'office-open' }
  }
  const menus: MegaMenuDef[] = NAV_GROUPS.map(([title, keys]) => {
    const links = keys.map(link).filter((l): l is MegaLink => !!l)
    const per = Math.ceil(links.length / Math.min(3, Math.max(1, Math.ceil(links.length / 4))))
    const columns: MegaMenuDef['columns'] = []
    for (let i = 0; i < links.length; i += per) columns.push({ title: i === 0 ? title : '', links: links.slice(i, i + per) })
    return { key: title, label: title, feature: GROUP_FEATURE[title], columns }
  })
  menus.unshift({
    key: 'workspace', label: 'My workspace',
    feature: { href: '/dashboard', title: 'Your dashboard', text: 'Today’s tasks, messages, deals and earnings at a glance.', image: 'team-boardroom', cta: 'Go to dashboard' },
    columns: [
      { title: 'Every day', links: [...['home', 'action-os', 'messages'].map(link).filter((l): l is MegaLink => !!l), { href: '/features', label: 'All features', desc: 'Every COLLABIZ module in one place', thumb: 'office-loft' }] },
      { title: 'Account', links: [
        { href: '/vault', label: 'My documents', desc: 'Contracts and files', thumb: 'finance-report' },
        { href: '/profile', label: 'Settings', desc: 'Profile, company, security', thumb: 'office-open' },
        { href: '/help', label: 'Help & support', desc: 'Guides and tickets', thumb: 'team-desk' },
      ] },
    ],
  })
  // Unite World: one door to everything Unite Group, the same groups as its own sidebar, plus the public Unite pages.
  menus.push({
    key: 'unite-world', label: 'Unite World',
    feature: { href: UNITE_WORLD_HOME, title: 'Unite World', text: 'Work with Unite Group: its businesses, products, energy, new ventures and club. Your earnings stay in COLLABIZ.', image: 'energy-panel-roof', cta: 'Enter Unite World' },
    columns: [
      { title: 'Unite businesses', links: [
        { href: '/ventures', label: 'All Unite businesses', desc: 'Every Unite Group business and how to work with it', thumb: 'global-skyline' },
        { href: '/unite-world/apps', label: 'Unite Apps', desc: 'Innovation apps, live or coming soon', thumb: 'tech-data' },
        ...UNITE_GROUPS[0][1].map(link).filter((l): l is MegaLink => !!l)] },
      ...UNITE_GROUPS.slice(1, 2).map(([title, keys]) => ({ title, links: keys.map(link).filter((l): l is MegaLink => !!l) })),
      { title: 'New ventures & network', links: [...UNITE_GROUPS.slice(2).flatMap(([, keys]) => keys).map(link).filter((l): l is MegaLink => !!l),
        { href: '/businesses', label: 'Unite Group public pages', desc: 'Businesses, catalogue, store and companies', thumb: 'global-skyline' }] },
    ],
  })
  return menus
}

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
  return (
    <div className="cz-mm" ref={root} onMouseLeave={() => hover(null, 180)}>
      <nav aria-label={label} className="cz-mm-nav">
        {menus.map((m) => (
          <button key={m.key} type="button" className="cz-mm-trigger" data-mega={m.key} aria-expanded={open === m.key} aria-controls={`mm-${m.key.replace(/\W/g, '')}`}
            data-active={active(m) || undefined} onClick={() => click(m.key)} onMouseEnter={() => hover(m.key, open ? 0 : 120)}>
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
