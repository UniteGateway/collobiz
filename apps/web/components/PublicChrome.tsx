'use client';
import React from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useSession } from '@/lib/session';
import { GuideChat } from './GuideChat';
import { AppDownload, PageVideos, SocialIcons } from './SiteKit';
import { MegaAccordion, MegaNav, PUBLIC_MENUS } from './MegaMenu';
import { PmReveal } from './PmReveal';

/**
 * Corporate header: logo, five drop-down menus, Board Rooms, Sign in and Get started. On phones and tablets: logo,
 * Get started and a menu button that opens a full-screen menu (the same menus as an accordion, then the main actions).
 */
export function PublicHeader() {
  const { me } = useSession();
  const path = usePathname();
  const [open, setOpen] = React.useState(false);
  React.useEffect(() => { setOpen(false); }, [path]);
  React.useEffect(() => {
    if (!open) return;
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    document.addEventListener('keydown', key);
    document.documentElement.style.overflow = 'hidden';
    return () => { document.removeEventListener('keydown', key); document.documentElement.style.overflow = ''; };
  }, [open]);
  return (
    <>
      <a href="#main" className="cz-skip">Skip to content</a>
      <header className="cz-topbar cz-topbar-mega cz-ph" data-public-header>
        <Link href="/" className="cz-brand" aria-label="COLLABIZ home"><img src="/brand/collabiz-mark.svg" alt="" width={30} height={30} /><span>collabiz</span></Link>
        <MegaNav menus={PUBLIC_MENUS} />
        <div className="cz-spacer" />
        <div className="cz-ph-actions">
          <Link href="/board-rooms" className="cz-ph-link" data-board-rooms-nav aria-current={path?.startsWith('/board-rooms') ? 'page' : undefined}>Board Rooms</Link>
          {me ? <Link href="/dashboard" className="cz-btn cz-btn-accent cz-btn-sm">My dashboard</Link> : (
            <>
              <Link href="/login" className="cz-ph-link cz-ph-signin">Sign in</Link>
              <Link href="/start" className="cz-btn cz-btn-accent cz-btn-sm">Get started</Link>
            </>
          )}
        </div>
        <button type="button" className="cz-ph-burger" aria-expanded={open} aria-controls="cz-ph-drawer" aria-label={open ? 'Close menu' : 'Open menu'} onClick={() => setOpen(!open)}>
          <span aria-hidden /><span aria-hidden /><span aria-hidden />
        </button>
      </header>
      {open && (
        <div className="cz-ph-drawer" id="cz-ph-drawer" role="dialog" aria-modal="true" aria-label="Menu">
          <nav aria-label="Mobile" className="cz-ph-drawer-body">
            <div className="cz-ph-quick">
              <Link href="/deals" data-deals-nav><strong>Business deals</strong><small>Checked deals, by category</small></Link>
              <Link href="/board-rooms"><strong>Board Rooms</strong><small>Discuss and negotiate live</small></Link>
            </div>
            <MegaAccordion menus={PUBLIC_MENUS} />
          </nav>
          <div className="cz-ph-drawer-foot">
            {me ? <Link href="/dashboard" className="cz-btn cz-btn-accent cz-btn-lg">My dashboard</Link> : <><Link href="/start" className="cz-btn cz-btn-accent cz-btn-lg">Get started free</Link><Link href="/login" className="cz-btn cz-btn-secondary cz-btn-lg">Sign in</Link></>}
          </div>
        </div>
      )}
    </>
  );
}

/** Unite business logos along the top of the footer (each links to the business page). */
const FOOT_BRANDS: [string, string][] = [['sunx', 'SunX'], ['sungate', 'SUNGATE'], ['roofz', 'ROOFZ'], ['unite-powertek', 'Unite Powertek'], ['bizo', 'BIZO'], ['nano-bazar', 'Nano Bazar'],
  ['unite-learning', 'Unite Learning'], ['u-meet', 'U meet'], ['real-bricks', 'Real Bricks'], ['ev-saathi', 'EV Saathi'], ['unieco', 'UNIECO'], ['vidplay', 'VidPlay']];

/** Large footer on every page, before and after sign-in. Social icons show the links Unite admins set (Admin → Website content). */
export function SiteFooter() {
  const { me } = useSession();
  return (
    <footer className="cz-bigfoot" data-footer>
      <div className="cz-container">
        <div className="cz-bigfoot-brands" aria-label="Unite businesses">
          {FOOT_BRANDS.map(([slug, name]) => <Link key={slug} href={`/businesses/${slug}`} title={name}><img src={`/brands/${slug}.png`} alt={name} loading="lazy" decoding="async" /></Link>)}
        </div>
        <div className="cz-bigfoot-top">
          <div className="cz-bigfoot-brand">
            <span className="cz-bigfoot-logo"><img src="/brand/collabiz-mark.svg" alt="" />COLLABIZ</span>
            <p>The Unite-first B2B collaboration network. Buy from Unite, sell Unite products, grow your business and earn as a partner — in one account.</p>
            <a className="cz-bigfoot-phone" href="tel:+919667660773">+91 96676 60773</a>
          </div>
          <div className="cz-bigfoot-follow">
            <SocialIcons size="xl" showPending heading={<h4>Follow Unite Group</h4>} />
            <AppDownload heading={<h4>Get the COLLABIZ app</h4>} />
            <Link href="/start" className="cz-btn cz-btn-accent">Get started free</Link>
          </div>
        </div>
        <div className="cz-bigfoot-grid" data-cols={me ? 5 : 4}>
          <nav aria-label="Get started"><h4>Get started</h4><Link href="/businesses">Buy from Unite</Link><Link href="/partner-with-unite">Sell Unite products</Link><Link href="/join">Grow my business</Link><Link href="/signup">Earn as a partner</Link></nav>
          <nav aria-label="Explore"><h4>Explore</h4><Link href="/how-it-works">How it works</Link><Link href="/deals">Business deals</Link><Link href="/board-rooms">Board Rooms</Link><Link href="/opportunities/public">Opportunities</Link><Link href="/club">Industry Club</Link><Link href="/unite-club">Unite Club</Link><Link href="/catalogue">Catalogue</Link><Link href="/store">Store</Link><Link href="/membership">Membership</Link></nav>
          <nav aria-label="Company"><h4>Company</h4><Link href="/about">About</Link><Link href="/group-companies">Unite Group</Link><Link href="/success-stories">Success stories</Link><Link href="/locations">Partner locations</Link><Link href="/umeet">U meet</Link></nav>
          {me && <nav aria-label="Your account"><h4>Your account</h4><Link href="/dashboard">Dashboard</Link><Link href="/action-os">My tasks</Link><Link href="/inbox">Messages</Link><Link href="/earnings">Earnings</Link><Link href="/profile">Settings</Link></nav>}
          <nav aria-label="Support"><h4>Support</h4><Link href="/support/contact">Contact &amp; FAQs</Link><Link href="/club/terms">Terms</Link><Link href="/club/legal">Legal documents</Link><Link href="/verify-certificate">Verify a certificate</Link><Link href="/settings/privacy">Privacy &amp; data rights</Link></nav>
        </div>
        <div className="cz-bigfoot-legal">
          <p>
            COLLABIZ is not an escrow bank, lender, securities exchange or regulated investment intermediary. Legal entities act as principals only
            when named in signed agreements. Earnings are never guaranteed; commissions become payable only on defined contractual triggers.
          </p>
          <p>© {new Date().getFullYear()} Unite Group · COLLABIZ</p>
        </div>
      </div>
    </footer>
  );
}
export const PublicFooter = SiteFooter;

/**
 * Photo band with breadcrumbs for public pages that have no hero of their own (terms, legal, registry, detail pages…).
 * Longest matching path prefix wins; pages with their own hero are not listed.
 */
const BANDS: [string, string, [string, string][]][] = [
  ['/club/terms', 'deal-signing', [['/club', 'Industry Club'], ['', 'Terms']]],
  ['/club/legal', 'finance-report', [['/club', 'Industry Club'], ['', 'Legal documents']]],
  ['/club/m', 'industry-engineer', [['/club', 'Industry Club'], ['', 'Member']]],
  ['/catalogue/', 'trade-warehouse', [['/catalogue', 'Catalogue'], ['', 'Product']]],
  ['/rfq/new', 'person-laptop', [['/opportunities/public', 'Opportunities'], ['', 'Post a requirement']]],
  ['/store/offers', 'unieco-packs', [['/store', 'Store'], ['', 'Offers']]],
  ['/verify-certificate', 'deal-signing', [['', 'Verify a certificate']]],
  ['/refer', 'team-handshake', [['', 'Referral']]],
  ['/unsubscribe', 'office-loft', [['', 'Email preferences']]],
];
function PathBand() {
  const path = usePathname() ?? '/';
  const hit = BANDS.filter(([p]) => (p.endsWith('/') ? path.startsWith(p) : path === p || path.startsWith(p + '/'))).sort((a, b) => b[0].length - a[0].length)[0];
  if (!hit) return null;
  const [, photo, crumbs] = hit;
  return (
    <div className="cz-pathband" data-pathband>
      <img src={`/photos/${photo}.webp`} alt="" fetchPriority="high" />
      <div className="cz-container"><nav aria-label="Breadcrumb"><Link href="/">Home</Link>{crumbs.map(([h, l]) => <React.Fragment key={l}><span aria-hidden>/</span>{h ? <Link href={h}>{l}</Link> : <span aria-current="page">{l}</span>}</React.Fragment>)}</nav></div>
    </div>
  );
}

export function PublicPage({ children }: { children: React.ReactNode }) {
  return (
    <>
      <PublicHeader />
      <main id="main"><PathBand />{children}<PageVideos /></main>
      <SiteFooter />
      <GuideChat />
      <PmReveal />
    </>
  );
}
