import { describe, expect, it } from 'vitest';
import { FINDER_PROGRAMS, PROGRAM_ACCEPTS, canCaMove, contextual, FINDER_GOALS, fitProgram, readFreeText, finderProgram } from './collab-finder';

const P = (code: string, status = finderProgram(code)!.defaultStatus) => ({ ...finderProgram(code)!, status, published: true });

describe('Smart Collab Finder rules', () => {
  it('catalogue codes are unique and every programme serves someone', () => {
    expect(new Set(FINDER_PROGRAMS.map((p) => p.code)).size).toBe(FINDER_PROGRAMS.length);
    for (const p of FINDER_PROGRAMS) expect(p.businessTypes.length + p.goals.length + p.resources.length).toBeGreaterThan(0);
  });
  it('explains each point and never treats an unrelated programme as eligible', () => {
    const f = fitProgram(P('powertrade'), { businessTypes: ['manufacturer'], goals: ['discounted_power'], resources: ['factory'], verified: true });
    expect(f).toMatchObject({ eligible: true, actionable: true, fit: 'strong' });
    expect(f.points).toBe(f.reasons.reduce((s, r) => s + r.points, 0));
    expect(fitProgram(P('powertrade'), { businessTypes: ['student'], goals: [], resources: [], verified: true })).toMatchObject({ eligible: false, fit: 'none', points: 0 });
  });
  it('required resources and states are mandatory; verification gates action, not eligibility', () => {
    expect(fitProgram(P('unite_solar_epc'), { businessTypes: ['contractor_epc'], goals: [], resources: [], verified: true }).eligible).toBe(false);
    const land = fitProgram(P('unite_developers', 'open'), { businessTypes: ['land_roof_owner'], goals: [], resources: ['land_roof'], state: 'KA', verified: true });
    expect(land.blockers).toContain('Not available in your state yet');
    const v = fitProgram(P('xchange'), { businessTypes: ['manufacturer'], goals: [], resources: ['products'], verified: false });
    expect(v).toMatchObject({ eligible: true, actionable: false });
  });
  it('only open and invite-only programmes accept applications', () => {
    expect(PROGRAM_ACCEPTS).toEqual(['open', 'invite_only']);
    expect(fitProgram(P('roofz'), { businessTypes: ['land_roof_owner'], goals: [], resources: ['land_roof'], verified: true })).toMatchObject({ eligible: true, actionable: false });
  });
  it('reads free text into codes and orders goals by business type', () => {
    expect(readFreeText('We manufacture steel structures and want lower electricity costs')).toMatchObject({ businessTypes: ['manufacturer'], resources: ['factory'], goals: expect.arrayContaining(['discounted_power']) });
    expect(contextual(FINDER_GOALS, ['office_bpo'])[0].for).toContain('office_bpo');
  });
  it('application statuses never jump to approval', () => {
    expect(canCaMove('submitted', 'approved')).toBe(false);
    expect(canCaMove('commercial_review', 'approved')).toBe(true);
    expect(canCaMove('rejected', 'submitted')).toBe(false);
  });
});
