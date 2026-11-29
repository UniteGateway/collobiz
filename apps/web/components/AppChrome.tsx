'use client';
/**
 * Signed-in header and sidebar tools (layout matching www.collabiz.co): search across the top, an AI Assistant that
 * routes a plain-language request to the right tool, an apps grid, an account menu and a "New" menu in the sidebar.
 * The AI Assistant only reads keywords and opens a page — it never writes or submits anything.
 */
import React, { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { Icon, type IconName } from '@collabiz/ui';
import type { Me } from '@/lib/session';

/** <details> menus close on outside click, Escape and navigation. */
function useDetails() {
  const ref = useRef<HTMLDetailsElement>(null);
  const path = usePathname();
  useEffect(() => { if (ref.current) ref.current.open = false; }, [path]);
  useEffect(() => {
    const click = (e: MouseEvent) => { if (ref.current?.open && !ref.current.contains(e.target as Node)) ref.current.open = false; };
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape' && ref.current?.open) { ref.current.open = false; ref.current.querySelector('summary')?.focus(); } };
    document.addEventListener('mousedown', click); document.addEventListener('keydown', key);
    return () => { document.removeEventListener('mousedown', click); document.removeEventListener('keydown', key); };
  }, []);
  return ref;
}

export function TopSearch() {
  const router = useRouter();
  const [q, setQ] = useState('');
  return (
    <form className="cz-topsearch" role="search" onSubmit={(e) => { e.preventDefault(); if (q.trim()) router.push(`/search?q=${encodeURIComponent(q.trim())}`); }}>
      <Icon name="search" size={17} />
      <input type="search" value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search for partners, projects, offers, businesses…" aria-label="Search COLLABIZ" autoComplete="off" />
    </form>
  );
}

/** Keyword → tool. First rule that matches wins; otherwise the request goes to search. */
export const AI_RULES: { words: RegExp; href: string; label: string }[] = [
  { words: /\b(bulk|together|pool|combine)\b/i, href: '/pools/new', label: 'Demand pool' },
  { words: /\b(start|launch|new business|business model)\b/i, href: '/launch', label: 'Launch a business' },
  { words: /\b(rooftop|roof|solar|plant|power|electricity|energy)\b/i, href: '/energy/register?side=plant', label: 'Energy listing' },
  { words: /\b(commission|refer|introduce|introduction)\b/i, href: '/comearn', label: 'COMEARN' },
  { words: /\b(lead|customer)\b/i, href: '/leads/new', label: 'Protected lead' },
  { words: /\b(barter|exchange|swap|part[- ]cash)\b/i, href: '/xchange', label: 'XCHANGE' },
  { words: /\b(franchise|dealer|dealership|distributor)\b/i, href: '/franchise', label: 'Franchise' },
  { words: /\b(tender|bid|rfq|project)\b/i, href: '/tenders', label: 'Tenders' },
  { words: /\b(invest|investor|capital|funding|jv|joint venture)\b/i, href: '/invest', label: 'Invest together' },
  { words: /\b(team|consortium|partner)\b/i, href: '/ai/team-builder', label: 'Team builder' },
  { words: /\b(sell|product|catalogue)\b/i, href: '/dealer', label: 'Sell Unite products' },
  { words: /\b(spare|idle|seats?|office|warehouse|truck|machine|capacity|have)\b/i, href: '/collab', label: 'What I have / need' },
];
export const routeFor = (text: string) => AI_RULES.find((r) => r.words.test(text)) ?? null;

export function AiAssistant() {
  const ref = useDetails();
  const router = useRouter();
  const [q, setQ] = useState('');
  const hit = q.trim().length > 2 ? routeFor(q) : null;
  const go = (text: string) => { const r = routeFor(text); router.push(r ? r.href : `/search?q=${encodeURIComponent(text)}`); };
  return (
    <details className="cz-ai" ref={ref}>
      <summary className="cz-ai-btn"><Icon name="sparkles" size={16} /><span>AI Assistant</span></summary>
      <div className="cz-ai-panel" role="dialog" aria-label="AI Assistant">
        <form onSubmit={(e) => { e.preventDefault(); if (q.trim()) go(q.trim()); }}>
          <label htmlFor="cz-ai-q"><strong>What do you want to do?</strong></label>
          <div className="cz-ai-row"><input id="cz-ai-q" value={q} onChange={(e) => setQ(e.target.value)} placeholder="e.g. I have a warehouse and two trucks" autoComplete="off" /><button type="submit" aria-label="Go" disabled={!q.trim()}><Icon name="arrow" size={16} /></button></div>
          {hit && <p className="cz-ai-hint">Opens <strong>{hit.label}</strong></p>}
          <div className="cz-ai-chips">{['I have an office with 30 seats', 'Start a business with my warehouse', 'List my rooftop for solar', 'Buy cables together in bulk'].map((c) => <button key={c} type="button" onClick={() => go(c)}>{c}</button>)}</div>
          <small>Takes you to the right tool. It reads keywords; it doesn’t write anything for you.</small>
        </form>
        <div className="cz-ai-tools">
          <Link href="/ai/matching"><Icon name="sparkles" size={18} /><span><strong>AI matching</strong><small>Explainable partner and opportunity matches</small></span></Link>
          <Link href="/ai/team-builder"><Icon name="teams" size={18} /><span><strong>Team builder</strong><small>Assemble a consortium for a project</small></span></Link>
          <Link href="/action-os"><Icon name="calendar" size={18} /><span><strong>My action plan</strong><small>This week’s priorities</small></span></Link>
        </div>
      </div>
    </details>
  );
}

const APPS: { href: string; t: string; s: string; icon: IconName; tone: string }[] = [
  { href: '/collab', t: 'COLLAB', s: 'Partners', icon: 'teams', tone: 'blue' },
  { href: '/business-offers', t: 'Business', s: 'Offers', icon: 'briefcase', tone: 'rose' },
  { href: '/launch', t: 'Launch', s: 'New business', icon: 'rocket', tone: 'violet' },
  { href: '/franchise', t: 'Franchise', s: '& dealership', icon: 'building', tone: 'amber' },
  { href: '/energy', t: 'Solar &', s: 'Green energy', icon: 'sun', tone: 'green' },
  { href: '/tenders', t: 'Projects', s: '& tenders', icon: 'tenders', tone: 'sky' },
  { href: '/xchange', t: 'XCHANGE', s: 'Barter & part-cash', icon: 'barter', tone: 'violet' },
  { href: '/invest', t: 'Investments', s: '& JV', icon: 'coins', tone: 'amber' },
  { href: '/comearn', t: 'COMEARN', s: 'Commissions', icon: 'coins', tone: 'green' },
  { href: '/businesses/roofz', t: 'ROOFZ', s: 'Rooftop business', icon: 'roof', tone: 'rose' },
  { href: '/powertrade', t: 'POWERTRADE', s: 'Power & tie-ups', icon: 'zap', tone: 'sky' },
  { href: '/venture-ai', t: 'Venture AI', s: 'New products', icon: 'sparkles', tone: 'blue' },
];
const APP_LINKS: [string, string][] = [['/ventures', 'All Unite businesses'], ['/marketplace', 'Opportunity marketplace'], ['/leads/new', 'Protected leads'], ['/pools', 'Demand pools'], ['/micro', 'Micro-contracts'],
  ['/capacity', 'Spare capacity'], ['/projects', 'Projects'], ['/crm/pipeline', 'CRM pipeline'], ['/earnings', 'Earnings'], ['/community', 'Community']];

/** Apps grid; also opened by the "More modules" tile on Home (event `cz-open-apps`). */
export function AppsMenu() {
  const ref = useDetails();
  useEffect(() => {
    const open = () => { if (ref.current) { ref.current.open = true; ref.current.querySelector<HTMLElement>('a')?.focus(); } };
    window.addEventListener('cz-open-apps', open);
    return () => window.removeEventListener('cz-open-apps', open);
  }, [ref]);
  return (
    <details className="cz-apps-menu" ref={ref}>
      <summary className="cz-icon-btn" aria-label="Apps and modules" title="Apps and modules"><Icon name="grid" size={18} /></summary>
      <div className="cz-apps-panel" role="menu" aria-label="Apps and modules">
        <div className="cz-apps-grid">{APPS.map((a) => <Link key={a.href} role="menuitem" href={a.href} data-tone={a.tone}><span><Icon name={a.icon} size={20} /></span><strong>{a.t}</strong><small>{a.s}</small></Link>)}</div>
        <div className="cz-apps-links">{APP_LINKS.map(([h, l]) => <Link key={h} role="menuitem" href={h}>{l}</Link>)}</div>
      </div>
    </details>
  );
}

export function AccountMenu({ me, logout, switchOrg }: { me: Me; logout: () => void; switchOrg: (id: string) => void }) {
  const ref = useDetails();
  const initials = me.fullName.split(/\s+/).map((p) => p[0]).slice(0, 2).join('').toUpperCase();
  const orgs = me.memberships.filter((m, i, a) => a.findIndex((x) => x.organizationId === m.organizationId) === i);
  return (
    <details className="cz-account" ref={ref}>
      <summary aria-label={`Account: ${me.fullName}`}><span className="cz-avatar" aria-hidden>{initials}</span><span className="cz-user-text"><strong>{me.fullName}</strong><span>{me.activeOrg?.name ?? 'No organization yet'}</span></span><Icon name="next" size={12} className="cz-account-chev" /></summary>
      <div className="cz-account-panel" role="menu" aria-label="Account">
        <div className="cz-account-head"><span className="cz-avatar" aria-hidden>{initials}</span><span><strong>{me.fullName}</strong><small>{me.email}</small></span></div>
        {orgs.length > 1 && (
          <label className="cz-account-org"><span>Active organization</span>
            <select className="cz-select" value={me.activeOrg?.id ?? ''} onChange={(e) => switchOrg(e.target.value)}>{orgs.map((o) => <option key={o.organizationId} value={o.organizationId}>{o.orgName}</option>)}</select>
          </label>
        )}
        <Link role="menuitem" href="/profile"><Icon name="settings" size={16} />Profile &amp; settings</Link>
        <Link role="menuitem" href="/company/team"><Icon name="teams" size={16} />Company &amp; team</Link>
        <Link role="menuitem" href="/vault"><Icon name="documents" size={16} />Documents</Link>
        <Link role="menuitem" href="/trust"><Icon name="verify" size={16} />Trust Score</Link>
        <Link role="menuitem" href="/profile/whatsapp"><Icon name="messages" size={16} />Collab on WhatsApp</Link>
        <Link role="menuitem" href="/help"><Icon name="help" size={16} />Help &amp; support</Link>
        <button type="button" role="menuitem" onClick={logout}><Icon name="logout" size={16} />Sign out</button>
      </div>
    </details>
  );
}

const NEW: [string, string, string, IconName][] = [
  ['/business-offers/new', 'Business offer', 'Partnership, contract, capacity, sale', 'briefcase'],
  ['/collab', 'What I have / need', 'Get matched with businesses', 'teams'],
  ['/leads/new', 'Protected lead', 'Register a customer introduction', 'leads'],
  ['/energy/register?side=plant', 'Energy listing', 'Plant capacity or power demand', 'sun'],
  ['/launch', 'Launch a business', 'Turn what you have into a business model', 'rocket'],
  ['/pools/new', 'Demand pool', 'Combine orders for a bulk price', 'users'],
  ['/micro/new', 'Micro-contract', 'Small paid work package', 'check'],
  ['/capacity/mine?publish=1', 'Spare capacity', 'People, seats, vehicles, machines', 'calendar'],
];
export function NewMenu() {
  const ref = useDetails();
  return (
    <details className="cz-new" ref={ref}>
      <summary className="cz-btn cz-btn-accent cz-new-btn" title="Create something new"><Icon name="plus" size={16} /><span>New</span></summary>
      <div className="cz-new-panel" role="menu" aria-label="Create">
        {NEW.map(([h, t, s, i]) => <Link key={h} role="menuitem" href={h}><span className="cz-menu-icon"><Icon name={i} size={16} /></span><span><strong>{t}</strong><small>{s}</small></span></Link>)}
      </div>
    </details>
  );
}

export type { React };
