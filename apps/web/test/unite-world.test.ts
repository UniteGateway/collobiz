import { describe, expect, it } from 'vitest';
import { UNITE_APPS, UNITE_DIVISIONS, divisionOf, isUniteApp } from '@collabiz/types';
import { countLine, divisionSlugs, otherRows, visibleOf, type UniteRow } from '../components/UniteWorld';

const row = (slug: string, open = false): UniteRow => ({ id: slug, slug, name: slug, category: '', sector: 'solar', tagline: '', summary: '', stage: 'pilot', open, availability: '', company: null, myInterest: null, openOffers: 0 });

describe('Unite World layout', () => {
  it('has the ten main businesses the user asked for, each once, and no business in two of them', () => {
    expect(UNITE_DIVISIONS.map((d) => d.name)).toEqual(['Unite Solar', 'Unite Powertek', 'Unite Academy', 'Unite Exim', 'Unite Fintech', 'Unite EV', 'Unite Biofix', 'Elwin', 'UNITIF', 'Unite Manufacturing']);
    const all = UNITE_DIVISIONS.flatMap((d) => divisionSlugs(d));
    expect(new Set(all).size).toBe(all.length);
    expect(new Set(UNITE_APPS).size).toBe(UNITE_APPS.length);
  });
  it('labels each app with its main business, and leaves non-app businesses outside "Other" when they have a main business', () => {
    expect(divisionOf('sunx')?.name).toBe('Unite Solar');
    expect(divisionOf('unite-cement')?.name).toBe('Unite Manufacturing');
    expect(divisionOf('bizo')).toBeNull();
    expect(isUniteApp('bizo')).toBe(true);
    expect(otherRows([row('bizo'), row('unite-cement'), row('something-new')]).map((r) => r.slug)).toEqual(['something-new']);
    // a brand product an admin adds later goes under Unite Manufacturing, not "Other"
    const tiles = { ...row('unite-tiles'), brandProduct: true };
    expect(otherRows([tiles])).toEqual([]);
    expect(divisionSlugs(UNITE_DIVISIONS.find((d) => d.key === 'manufacturing')!, [tiles])).toContain('unite-tiles');
  });
  it('counts what a partner can see and how many wait for regulatory review', () => {
    const solar = UNITE_DIVISIONS.find((d) => d.key === 'solar')!;
    const { shown, waiting } = visibleOf(divisionSlugs(solar), [row('sunx', true), row('roofz')]);
    expect(shown.map((r) => r.slug)).toEqual(['sunx', 'roofz']);
    expect(waiting).toBe(divisionSlugs(solar).length - 2);
    expect(countLine(shown, 0)).toBe('2 businesses · 1 open to partners');
    expect(countLine([], 3)).toBe('Waiting for regulatory review');
    expect(countLine([], 0)).toBe('Coming soon');
  });
});
