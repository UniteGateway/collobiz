'use client';
import React from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useSession } from '@/lib/session';
import { GuideChat } from './GuideChat';
import { AppDownload, PageVideos, SocialIcons } from './SiteKit';
import { MegaAccordion, MegaNav, PUBLIC_MENUS } from './MegaMenu';

/** Full-width mega menus with thumbnails (components/MegaMenu.tsx); an accordion of the same menus on phones. */
export function PublicHeader() {
  const { me } = useSession();
  return (
    <>
      <a href="#main" className="cz-skip">Skip to content</a>
      <header className="cz-topbar cz-topbar-mega">
        <details className="cz-public-menu">
          <summary aria-label="Open menu">Menu</summary>
          <nav aria-label="Mobile"><MegaAccordion menus={PUBLIC_MENUS} /><Link href="/deals" className="cz-btn cz-btn-ghost">Business deals</Link><Link href="/board-rooms" className="cz-btn cz-btn-ghost">Board Rooms</Link>{me ? <Link href="/dashboard" className="cz-btn cz-btn-accent">My dashboard</Link> : <><Link href="/start" className="cz-btn cz-btn-accent">Get started</Link><Link href="/login" className="cz-btn cz-btn-ghost">Sign in</Link></>}</nav>
        </details>
        <Link href="/" className="cz-brand" aria-label="COLLABIZ home"><img src="/brand/collabiz-mark.svg" alt="" width={30} height={30} /><span>collabiz</span></Link>
        <MegaNav menus={PUBLIC_MENUS} />
        <div className="cz-spacer" />
        <Link href="/deals" className="cz-btn cz-btn-ghost cz-btn-sm" data-deals-nav>Business deals</Link>
        <Link href="/board-rooms" className="cz-btn cz-btn-ghost cz-btn-sm" data-board-rooms-nav>Board Rooms</Link>
        {me ? <Link href="/dashboard" className="cz-btn cz-btn-accent cz-btn-sm">My dashboard</Link> : (
          <>
            <Link href="/login" className="cz-btn cz-btn-ghost cz-btn-sm cz-hide-xs">Sign in</Link>
            <Link href="/start" className="cz-btn cz-btn-accent cz-btn-sm">Get started</Link>
          </>
        )}
      </header>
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
    </>
  );
}
