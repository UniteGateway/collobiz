import { describe, it, expect } from 'vitest';
import { accessDenial } from '../components/Screen';
import { PERSONAS } from '@collabiz/types';
import { ACCOUNT_KEYS, EVERYDAY, MODULES, NAV_GROUPS, moduleFor, partnerNav } from '../lib/navigation';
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
    const placed = [...EVERYDAY, ...NAV_GROUPS.flatMap(([, keys]) => keys), ...ACCOUNT_KEYS, 'eb5'];
    expect(new Set(placed).size).toBe(placed.length); // no module in two groups
    expect([...placed].sort()).toEqual(MODULES.map((m) => m.key).sort()); // and none left out
    for (const m of MODULES) { expect(m.desc, m.key).toBeTruthy(); expect(m.label).not.toMatch(/^[A-Z]{4,}$/); } // plain names; brand names are subtitles
    expect(NAV_GROUPS.map(([t]) => t)).toEqual(['Find work', 'My deals', 'Money', 'Unite', 'Network']);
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
      expect([...hrefs].sort()).toEqual(plain); // same modules, only the order changes
      if (p.modules.length) { const first = sections.find((s) => s.title?.startsWith('For you')); expect(first?.items.length).toBe(p.modules.length); }
    }
    expect(partnerNav(verified).flatMap((s) => s.items).some((i) => i.href === '/features')).toBe(true);
  });
});
