import { describe, expect, it } from 'vitest';
import { PfMarketSchema, PfProductSchema, PF_STARTER_MARKETS, PF_STARTER_PRODUCTS, pfCombine, pfEvidence, pfHits, pfScore, pfSizing, type PfSignal } from './product-factory';

const now = new Date('2026-12-06T00:00:00Z');
const sig = (p: Partial<PfSignal>): PfSignal => ({ kind: 'feed', ref: 'x', title: '', text: '', url: 'https://example.org/n', source: 'test', date: '2026-12-01', country: null, ...p });

describe('Product Factory', () => {
  it('matches whole words and phrases only', () => {
    expect(pfHits('Supply of belt conveyor for mines', ['conveyor', 'pump'])).toEqual(['conveyor']);
    expect(pfHits('Conveyors and pumping stations', ['conveyor'])).toEqual([]);
    expect(pfHits('Atmospheric water generators — Dubai', ['atmospheric water', 'dubai'])).toEqual(['atmospheric water', 'dubai']);
  });

  it('evidence needs both the product and the market (by name or country)', () => {
    const product = { keywords: ['conveyor'] }; const market = { keywords: ['telangana'], country: 'IN' };
    const ev = pfEvidence(product, market, [
      sig({ ref: 'a', title: 'Belt conveyor for coal handling, Telangana' }),
      sig({ ref: 'b', title: 'Conveyor supply', country: 'IN' }),
      sig({ ref: 'c', title: 'Conveyor supply', country: 'DE' }),
      sig({ ref: 'd', title: 'Pump house, Telangana' }),
    ]);
    expect(ev.map((e) => e.ref)).toEqual(['a', 'b']);
  });

  it('scores evidence, recency, pooled demand and fit; no evidence stays low and says so', () => {
    const none = pfScore({ evidence: [], energy: 'solar', offGridNeed: false, hasSizing: false, now });
    expect(none.score).toBeLessThanOrEqual(15); expect(none.label).toBe('No evidence yet'); expect(none.notes[0]).toMatch(/No demand evidence/);
    const ev = [1, 2, 3].map((i) => ({ kind: 'feed' as const, ref: `r${i}`, title: 't', url: null, source: 's', date: '2026-12-01', matched: ['x'], marketMatch: true }));
    const s = pfScore({ evidence: [...ev, { ...ev[0], ref: 'p', kind: 'pool' }], energy: 'solar_battery', offGridNeed: true, hasSizing: true, now });
    expect(s.parts).toEqual({ demand: 40, recency: 20, pooled: 8, fit: 15 }); expect(s.score).toBe(83); expect(s.label).toBe('Strong signal');
  });

  it('sizes solar only from entered load and sun hours', () => {
    expect(pfSizing({ loadKw: 5, hoursPerDay: 8 }, { peakSunHours: null }, 'solar')).toBeNull();
    expect(pfSizing({ loadKw: 5, hoursPerDay: 8 }, { peakSunHours: 5 }, 'efficiency')).toBeNull();
    const s = pfSizing({ loadKw: 5, hoursPerDay: 8 }, { peakSunHours: 5 }, 'solar_battery')!;
    expect(s.dailyKwh).toBe(40); expect(s.pvKwp).toBeCloseTo(10.67, 2); expect(s.batteryKwh).toBe(30);
    expect(s.assumptions.at(-1)).toMatch(/Estimate only/);
  });

  it('combines products × fitting energy × markets, best first', () => {
    const c = pfCombine(
      [{ id: 'awg', name: 'Atmospheric water generator', category: 'Water', keywords: ['atmospheric water'], energyFit: ['solar_battery', 'solar_hybrid'], loadKw: null, hoursPerDay: null, active: true },
        { id: 'off', name: 'Off', category: 'x', keywords: ['x'], energyFit: ['solar'], loadKw: null, hoursPerDay: null, active: false }],
      [{ code: 'uae', name: 'UAE (Dubai)', country: 'AE', keywords: ['dubai'], peakSunHours: null, active: true }, { code: 'in', name: 'India', country: 'IN', keywords: ['india'], peakSunHours: null, active: true }],
      [sig({ ref: 'w', title: 'Atmospheric water generators for Dubai schools' })], now);
    expect(c).toHaveLength(4);
    expect(c[0]).toMatchObject({ productId: 'awg', marketCode: 'uae', title: 'Solar + battery-powered atmospheric water generator — UAE (Dubai)' });
    expect(c[0].evidence).toHaveLength(1);
    expect(c.filter((x) => x.marketCode === 'in').every((x) => x.evidence.length === 0)).toBe(true);
  });

  it('a notice that names a market is not counted for other markets in the same country', () => {
    const p = [{ id: 'c', name: 'Conveyor system', category: 'x', keywords: ['conveyor'], energyFit: ['solar' as const], loadKw: null, hoursPerDay: null, active: true }];
    const m = [{ code: 'tg', name: 'Telangana', country: 'IN', keywords: ['telangana'], peakSunHours: null, active: true }, { code: 'gj', name: 'Gujarat', country: 'IN', keywords: ['gujarat'], peakSunHours: null, active: true }];
    const c = pfCombine(p, m, [sig({ ref: 'a', title: 'Belt conveyor, Telangana', country: 'IN' }), sig({ ref: 'b', title: 'Conveyor supply (no place given)', country: 'IN' })], now);
    expect(c.find((x) => x.marketCode === 'tg')!.evidence.map((e) => e.ref)).toEqual(['a', 'b']);
    expect(c.find((x) => x.marketCode === 'gj')!.evidence.map((e) => e.ref)).toEqual(['b']);
  });

  it('starter catalogue is valid and carries no invented loads or sun hours', () => {
    for (const p of PF_STARTER_PRODUCTS) { expect(PfProductSchema.safeParse(p).success).toBe(true); expect(p.loadKw ?? null).toBeNull(); }
    for (const m of PF_STARTER_MARKETS) { expect(PfMarketSchema.safeParse(m).success).toBe(true); expect(m.peakSunHours ?? null).toBeNull(); }
  });
});
