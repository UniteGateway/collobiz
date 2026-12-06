import { describe, it, expect } from 'vitest';
import { accessDenial } from '../components/Screen';
import { PERSONAS } from '@collabiz/types';
import { ACCOUNT_KEYS, EVERYDAY, MODULES, NAV_GROUPS, UNITE_GROUPS, UNITE_WORLD_KEYS, UNITE_WORLD_MODULE, inUniteWorld, moduleFor, partnerNav, uniteWorldNav } from '../lib/navigation';
import type { Me } from '../lib/session';

const base: Me = {
  id: 'u', email: 'a@b.c', fullName: 'A B', emailVerified: true, phoneVerified: false, mfaEnabled: false, mfaVerified: false, mfaRequired: false,
  activeOrg: { id: 'o', type: 'partner_company', name: 'Org', verificationStatus: 'submitted', membershipLevel: 'registered' },
  orgRoles: ['org_member'], platformRoles: [], capabilities: [], memberships: [],
};

describe('client access gate (UX mirror of API rules)', () => {
  it('public screens never deny', () => expect(accessDenial('public', null)).toBeNull());
  it('signed-out users are sent to login', () => expect(accessDenial('partner', null)?.action?.href).toBe('/login'));
  it('unverified partners cannot use verified-partner screens', () => {
    expect(accessDenial('verified-partner', base)?.action?.href).toBe('/onboarding/status');
    expect(accessDenial('verified-partner', { ...base, activeOrg: { ...base.activeOrg!, verificationStatus: 'verified' } })).toBeNull();
  });
  it('users without an organization are sent to onboarding', () => {
    expect(accessDenial('partner', { ...base, activeOrg: null })?.action?.href).toBe('/onboarding/account-type');
  });
  it('team management needs owner/admin', () => {
    expect(accessDenial('org-owner', base)).not.toBeNull();
    expect(accessDenial('org-owner', { ...base, orgRoles: ['org_owner'] })).toBeNull();
  });
  it('admin screens need a platform role', () => {
    expect(accessDenial('super-admin', base)).not.toBeNull();
    expect(accessDenial('super-admin', { ...base, platformRoles: ['super_admin'] })).toBeNull();
  });
  it('navigation is task-based and compact (audit §3.2): no registry titles, no parameterised routes', () => {
    const verified = { ...base, activeOrg: { ...base.activeOrg!, verificationStatus: 'verified' } };
    const sections = partnerNav(verified);
    const items = sections.flatMap((s) => s.items);
    // The audit (§3.2) asked for ~15 flat entries. The menu was later rebuilt as grouped, foldable sections (requested
    // redesign): what must stay compact is what shows before anything is unfolded, and no module may appear twice.
    expect(sections.filter((s) => !s.collapsed).flatMap((s) => s.items).length).toBeLessThanOrEqual(25);
    expect(new Set(items.map((i) => i.href)).size).toBe(items.length);
    for (const it of items) { expect(it.href.includes('[')).toBe(false); expect(it.icon).toBeTruthy(); }
    expect(items.map((i) => i.label)).not.toContain('OTP & Email Verification');
    expect(partnerNav(base).flatMap((s) => s.items)[0]).toMatchObject({ href: '/onboarding/status' }); // unverified: verification first
    expect(partnerNav({ ...verified, capabilities: ['commission.approve'] }).some((s) => s.title === 'Finance')).toBe(true);
  });
  it('every page maps to the most specific module', () => {
    expect(moduleFor('/marketplace/map')?.key).toBe('opportunities');
    expect(moduleFor('/opportunities/abc')?.key).toBe('opportunities');
    expect(moduleFor('/projects/1/milestones')?.key).toBe('projects');
    expect(moduleFor('/earnings/live')?.key).toBe('earnings');
    expect(moduleFor('/login')).toBeNull();
    // A few tabs deliberately link into another module (cross-links); every other tab must belong to its own module.
    const CROSS_LINKS = new Set(['/powertrade', '/solar/proposal']);
    for (const m of MODULES) for (const [h] of m.tabs ?? []) if (!CROSS_LINKS.has(h)) expect(moduleFor(h)?.key).toBe(m.key);
  });

  it('clear app: every module is in exactly one place, in plain words, and nothing is lost', () => {
    const placed = [...EVERYDAY, ...NAV_GROUPS.flatMap(([, keys]) => keys), UNITE_WORLD_MODULE, ...UNITE_WORLD_KEYS, ...ACCOUNT_KEYS, 'eb5'];
    expect(new Set(placed).size).toBe(placed.length); // no module in two groups
    expect([...placed].sort()).toEqual(MODULES.map((m) => m.key).sort()); // and none left out
    for (const m of MODULES) { expect(m.desc, m.key).toBeTruthy(); expect(m.label).not.toMatch(/^[A-Z]{4,}$/); } // plain names; brand names are subtitles
    expect(NAV_GROUPS.map(([t]) => t)).toEqual(['Find work', 'My deals', 'Money', 'Network']);
    expect(UNITE_GROUPS.map(([t]) => t)).toEqual(['Sell & partner', 'Energy', 'New ventures', 'Unite network']);
  });
  it('clear app: a role puts its modules first without hiding or repeating any', () => {
    const verified = { ...base, activeOrg: { ...base.activeOrg!, verificationStatus: 'verified' } };
    const keys = new Set(MODULES.map((m) => m.key));
    const plain = partnerNav(verified).flatMap((s) => s.items).map((i) => i.href).sort();
    for (const p of PERSONAS) {
      for (const k of p.modules) expect(keys.has(k), `${p.key} → ${k}`).toBe(true);
      const sections = partnerNav(verified, {}, null, p.key);
      const hrefs = sections.flatMap((s) => s.items).map((i) => i.href);
      expect(new Set(hrefs).size).toBe(hrefs.length);
      // Every module of the plain menu is still there; the only extras are For you shortcuts into Unite World.
      for (const h of plain) expect(hrefs, `${p.key} keeps ${h}`).toContain(h);
      const uniteHomes = new Set(UNITE_WORLD_KEYS.map((k) => MODULES.find((m) => m.key === k)!.home));
      for (const h of hrefs.filter((x) => !plain.includes(x))) expect(uniteHomes.has(h), `${p.key} extra ${h}`).toBe(true);
      if (p.modules.length) { const first = sections.find((s) => s.title?.startsWith('For you')); expect(first?.items.length).toBe(p.modules.filter((k) => k !== UNITE_WORLD_MODULE).length); } // Unite World is already the top-block link
    }
    expect(partnerNav(verified).flatMap((s) => s.items).some((i) => i.href === '/features')).toBe(true);
  });

  it('unite world: a separate space with its own menu; the COLLABIZ menu is short and keeps the money', () => {
    const verified = { ...base, activeOrg: { ...base.activeOrg!, verificationStatus: 'verified' } };
    const homeOf = (k: string) => MODULES.find((m) => m.key === k)!.home;
    // COLLABIZ menu: no Unite World module, one door to it, and at most 10 links before anything is unfolded.
    const main = partnerNav(verified, {}, null, null, '/dashboard');
    const mainHrefs = main.flatMap((s) => s.items).map((i) => i.href);
    for (const k of UNITE_WORLD_KEYS) expect(mainHrefs, k).not.toContain(homeOf(k));
    expect(mainHrefs.filter((h) => h === '/unite-world')).toHaveLength(1);
    expect(main.filter((s) => !s.collapsed).flatMap((s) => s.items).length).toBeLessThanOrEqual(10);
    expect(mainHrefs).toContain('/earnings');
    // Inside Unite World: every Unite module once, a way back, and the member's earnings (money stays in COLLABIZ).
    for (const path of ['/unite-world', '/unite-solar/join', '/venture-ai/new', '/product-factory', '/powerroi/solar', '/dealer']) {
      expect(inUniteWorld(path), path).toBe(true);
      expect(partnerNav(verified, {}, null, null, path)).toEqual(uniteWorldNav());
    }
    for (const path of ['/dashboard', '/marketplace', '/earnings', '/collab', '/features', '/community']) expect(inUniteWorld(path), path).toBe(false);
    const uw = uniteWorldNav().flatMap((s) => s.items).map((i) => i.href);
    expect(new Set(uw).size).toBe(uw.length);
    for (const k of UNITE_WORLD_KEYS) expect(uw).toContain(homeOf(k));
    expect(uw).toEqual(expect.arrayContaining(['/dashboard', '/unite-world', '/earnings']));
    // Members still setting up their company keep the normal menu (verification first) on every page.
    expect(partnerNav({ ...base, activeOrg: null }, {}, null, null, '/unite-world')[0].items[0].href).toBe('/onboarding/account-type');
  });
});
