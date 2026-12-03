import { describe, expect, it } from 'vitest';
import {
  amortise, DEFAULT_INPUTS, bessModel, bootModel, calculate, captiveModel, cashflow, compare, compareTenures, CRORE, DEFAULT_BESS, DEFAULT_BOOT, DEFAULT_CAPTIVE, DEFAULT_HYBRID, DEFAULT_SOLAR, DEFAULT_SOLAR_COST, DEFAULT_WIND,
  degrade, deliveredTariff, dispatch, emi, hybridModel, irr, LAKH, money, npv, parsePriceCsv, paybackYears, planCharging, scenarios, solarCost, solarModel, tornado, windModel, type BessInput,
} from './index';

const close = (a: number, b: number, tol = 1e-6) => expect(Math.abs(a - b)).toBeLessThanOrEqual(tol * Math.max(1, Math.abs(b)));

describe('BESS — the blueprint test case (₹4 Cr, 4.5 MWh, 2 cycles, 90% RTE, sell ₹5, buy ₹3)', () => {
  const noOm: BessInput = { ...DEFAULT_BESS, omPerYear: 0 };
  const r = bessModel(noOm);
  it('daily energy and money before O&M and financing', () => {
    close(r.daily.dischargeKwh, 9000); close(r.daily.chargeKwh, 10000);
    close(r.daily.chargingCost, 30000); close(r.daily.revenue, 45000); close(r.daily.margin, 15000);
  });
  it('annual figures, ROI and payback', () => {
    close(r.annual.revenue, 1.6425 * CRORE); close(r.annual.chargingCost, 1.095 * CRORE); close(r.annual.marginBeforeOm, 54.75 * LAKH);
    close(r.annual.roiBeforeOm!, 0.136875); close(r.annual.simplePaybackBeforeOm!, 7.3059, 1e-4);
  });
  it('after the illustrative ₹4 lakh O&M: margin, EMI, surplus, DSCR and payback match the dashboard page', () => {
    const b = bessModel(DEFAULT_BESS);
    close(b.annual.marginAfterOm, 50.75 * LAKH);
    close(b.cf.loan!.instalment, 4.05355 * LAKH, 1e-4);                 // ₹320 L at 9% for 10 years
    close(b.cf.debt, 320 * LAKH); close(b.cf.equity, 80 * LAKH);
    const y1 = b.cf.rows[0];
    close(y1.ebitda - y1.debtService, 2.11 * LAKH, 0.01);                  // ≈ ₹2.11 L
    close(y1.dscr!, 1.04, 0.01);
    close(b.annual.simplePaybackAfterOm!, 7.88, 0.001);
  });
  it('selling-tariff sensitivity after O&M (₹4.75 / 5.50 / 6.00 → 42.54 / 67.17 / 83.60 L)', () => {
    for (const [t, l] of [[4.75, 42.54], [5.5, 67.17], [6, 83.6]] as const) close(bessModel({ ...DEFAULT_BESS, sellTariff: t }).annual.marginAfterOm, l * LAKH, 1e-3);
  });
  it('charging split across sources, weighted tariff and a shortfall warning', () => {
    const plan = planCharging(10000, [{ name: 'Own solar', kind: 'own_solar', tariff: 2.6, share: 0.5 }, { name: 'IEX', kind: 'iex', tariff: 3, share: 0.5 }]);
    close(plan.totalCost, 5000 * 2.6 + 5000 * 3); close(plan.weightedTariff, 2.8);
    const short = planCharging(10000, [{ name: 'Solar', kind: 'own_solar', tariff: 2.5, availableKwhPerDay: 4000 }]);
    expect(short.shortfallKwh).toBe(6000); expect(short.issues[0].severity).toBe('error');
    close(deliveredTariff({ name: 'x', kind: 'iex', tariff: 3, exchangeFeePerKwh: 0.02, lossPct: 0.04 }), 3.02 / 0.96);
  });
  it('ageing and replacement are explicit; zero-cost replacement is flagged', () => {
    const aged = bessModel({ ...DEFAULT_BESS, calendarFadePct: 0.02, cycleFadePctPer1000: 0.02, lifetimeYears: 20, replacementCost: 2 * CRORE });
    expect(aged.capacityByYear[1]).toBeLessThan(1);
    expect(aged.replacements.length).toBeGreaterThan(0);
    expect(aged.cf.rows.find((x) => x.replacement > 0)).toBeTruthy();
    const free = bessModel({ ...DEFAULT_BESS, calendarFadePct: 0.05, lifetimeYears: 20 });
    expect(free.issues.some((i) => i.field === 'replacementCost')).toBe(true);
  });
  it('rejects impossible configurations', () => {
    expect(bessModel({ ...DEFAULT_BESS, roundTripEff: 1.2 }).issues.some((i) => i.severity === 'error')).toBe(true);
    expect(bessModel({ ...DEFAULT_BESS, usableMwh: 6, ratedMwh: 5 }).issues.some((i) => i.field === 'usableMwh')).toBe(true);
    expect(bessModel({ ...DEFAULT_BESS, pcsMw: 0.5, cyclesPerDay: 2 }).issues.some((i) => i.field === 'cyclesPerDay')).toBe(true); // 9 h a cycle
  });
});

describe('finance', () => {
  it('EMI formula, zero interest and 100% equity', () => {
    close(emi(3.2e7, 0.09, 10), 405362.5, 1e-4);
    close(emi(1.2e6, 0, 10), 10000);
    expect(amortise({ principal: 1.2e6, annualRate: 0, tenureYears: 10 }).totalInterest).toBe(0);
    const allEquity = solarModel({ ...DEFAULT_SOLAR, financing: { ...DEFAULT_SOLAR.financing, equityPct: 1 } });
    expect(allEquity.cf.loan).toBeNull(); expect(allEquity.cf.metrics.minDscr).toBeNull();
    close(allEquity.cf.metrics.projectIrr!, allEquity.cf.metrics.equityIrr!);
  });
  it('amortisation sums, moratorium and balloon', () => {
    const s = amortise({ principal: 1e7, annualRate: 0.09, tenureYears: 5, moratoriumMonths: 6 });
    close(s.periods.reduce((a, p) => a + p.principal, 0), 1e7);
    expect(s.periods.slice(0, 6).every((p) => p.principal === 0 && p.interest > 0)).toBe(true);
    expect(s.periods.length).toBe(66);
    const b = amortise({ principal: 1e7, annualRate: 0.09, tenureYears: 5, balloonPct: 0.3 });
    close(b.periods.reduce((a, p) => a + p.principal, 0), 1e7); expect(b.periods.at(-1)!.principal).toBeGreaterThan(3e6);
    const q = amortise({ principal: 1e7, annualRate: 0.09, tenureYears: 5, frequency: 'quarterly' });
    expect(q.periods.length).toBe(20);
  });
  it('IRR, NPV and payback', () => {
    close(irr([-100, 110])!, 0.1); close(npv(0.1, [-100, 110]), 0);
    expect(irr([100, 100])).toBeNull(); expect(irr([-100, -5])).toBeNull();
    close(paybackYears([-100, 40, 40, 40])!, 2.5); expect(paybackYears([-100, 10, 10])).toBeNull();
  });
  it('tenure comparison runs 5–20 years', () => { expect(compareTenures(1e7, 0.09).map((t) => t.tenureYears)).toEqual([5, 7, 10, 12, 15, 20]); });
});

describe('solar, wind and generation cost', () => {
  it('solar generation from daily yield with degradation', () => {
    const r = solarModel(DEFAULT_SOLAR);
    close(r.generationKwh[0], 1 * 1000 * 4.5 * 365); close(r.generationKwh[1], 1642500 * 0.995);
    close(r.daily.generationKwh, 4500); expect(r.generationKwh).toHaveLength(25);
    close(r.lifetimeGenerationKwh, degrade(1642500, 0.005, 25).reduce((a, b) => a + b, 0));
    expect(r.cf.metrics.projectIrr).not.toBeNull();
    close(r.cf.rows[0].revenue, 1642500 * 4.5);
    expect(r.cost.withFinancing).toBeGreaterThan(r.cost.withoutFinancing);
  });
  it('zero production yields no revenue and no IRR rather than an error', () => {
    const r = solarModel({ ...DEFAULT_SOLAR, dailyYieldKwhPerKwp: 0 });
    expect(r.cf.rows[0].revenue).toBe(0); expect(r.cf.metrics.projectIrr).toBeNull(); expect(r.cost.withoutFinancing).toBe(0);
  });
  it('negative margins show as negative cash flow, not hidden', () => {
    const r = solarModel({ ...DEFAULT_SOLAR, ppaTariff: 0.5 });
    expect(r.cf.rows[0].equityCashflow).toBeLessThan(0); expect(r.cf.metrics.minDscr!).toBeLessThan(1);
  });
  it('wind: MW × 1,000 × 8,760 × CUF', () => {
    const r = windModel(DEFAULT_WIND);
    close(r.generationKwh[0], 1 * 1000 * 8760 * 0.36); close(r.capex, 7 * CRORE); close(r.cf.rows[0].opex, 15 * LAKH);
  });
  it('own solar generation cost, LCOE, delivered and after BESS, and solar needed for the battery', () => {
    const c = solarCost(DEFAULT_SOLAR_COST);
    const lifetime = degrade(1642500, 0.005, 25).reduce((a, b) => a + b, 0);
    close(c.costPerKwh.withoutFinancing, (3.5 * CRORE + 25 * 5 * LAKH) / lifetime);
    expect(c.costPerKwh.discountedLcoe).toBeGreaterThan(c.costPerKwh.withoutFinancing); // discounting raises the per-kWh figure for a capex-heavy asset
    close(c.costPerKwh.afterBessLosses, c.costPerKwh.deliveredToBattery / 0.9);
    close(c.mwpForBess!, 10000 / (4500 * 0.8));
  });
});

describe('hybrid', () => {
  it('never creates energy: delivered = direct export + battery discharge ≤ renewable + grid charging', () => {
    const r = hybridModel(DEFAULT_HYBRID);
    const y = r.year1;
    close(y.deliveredKwh, y.directExportKwh + y.bessDischargeKwh, 1e-9);
    expect(y.bessDischargeKwh).toBeLessThanOrEqual((y.bessChargeRenewableKwh + y.bessChargeGridKwh) * 0.9 + 1e-6);
    expect(y.deliveredKwh).toBeLessThanOrEqual(y.solarKwh + y.windKwh + y.bessChargeGridKwh);
    expect(r.deliveredCufPct).toBeGreaterThan(0);
    // The 37% target is compared, not assumed.
    expect(r.targetCufPct).toBe(0.37);
    if (r.deliveredCufPct < 0.37) expect(r.issues.some((i) => i.field === 'targetCufPct')).toBe(true);
  });
  it('DC coupling captures clipped solar; AC coupling loses it', () => {
    const base = { ...DEFAULT_HYBRID, solarMwp: 3, solarAcMw: 1, exportMw: 1, chargeFromRenewableSurplusOnly: true };
    const ac = hybridModel({ ...base, coupling: 'ac' }), dc = hybridModel({ ...base, coupling: 'dc' });
    expect(ac.year1.clippedKwh).toBeGreaterThan(dc.year1.clippedKwh);
    expect(dc.year1.deliveredKwh).toBeGreaterThanOrEqual(ac.year1.deliveredKwh);
  });
  it('a battery with nothing to charge it is an error', () => {
    expect(hybridModel({ ...DEFAULT_HYBRID, solarMwp: 0, windMw: 0 }).issues.some((i) => i.severity === 'error')).toBe(true);
  });
  it('consolidated cash flow carries solar and BESS capex together, with no internal solar tariff', () => {
    const r = hybridModel(DEFAULT_HYBRID);
    close(r.capex, 2 * 3.5 * CRORE + 0.9 * CRORE);
    expect(r.cf.rows[0].purchaseCost).toBe(0); // only external grid charging is a purchase
  });
});

describe('IEX time-block dispatch', () => {
  const prices = [3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 8, 8, 8, 8, 4, 4];
  const base = { prices, blockHours: 1, usableKwh: 1000, pcsKw: 500, chargeEff: 0.95, dischargeEff: 0.95, maxCyclesPerDay: 1, buyAdderPerKwh: 0, sellDeductionPerKwh: 0, degradationCostPerKwh: 0 };
  it('charges in cheap blocks, discharges later in expensive blocks, within SOC and PCS limits', () => {
    const r = dispatch(base);
    expect(r.blocks.filter((b) => b.action === 'charge').every((b) => b.price === 3)).toBe(true);
    expect(r.blocks.filter((b) => b.action === 'discharge').every((b) => b.price === 8)).toBe(true);
    expect(Math.max(...r.blocks.map((b) => b.socKwh))).toBeLessThanOrEqual(1000 + 1e-6);
    expect(Math.max(...r.blocks.map((b) => Math.max(b.chargeKwh, b.dischargeKwh)))).toBeLessThanOrEqual(500 + 1e-6);
    close(r.cycles, 1, 1e-6);
    close(r.dailyMargin, 1000 * 0.95 * 8 - (1000 / 0.95) * 3, 1e-6);
    close(r.annualMargin, r.dailyMargin * 365);
  });
  it('flat prices or heavy fees: no trade, honest warning', () => {
    const flat = dispatch({ ...base, prices: Array(24).fill(5) });
    expect(flat.energySoldKwh).toBe(0); expect(flat.issues.some((i) => i.field === 'prices')).toBe(true);
    expect(dispatch({ ...base, degradationCostPerKwh: 6 }).energySoldKwh).toBe(0);
  });
  it('validates block count and parses ₹/MWh CSV', () => {
    expect(dispatch({ ...base, prices: [1, 2, 3] }).issues[0].severity).toBe('error');
    const p = parsePriceCsv('block,price\n1,3000\n2,3500\n3,8000');
    expect(p.unit).toBe('mwh'); expect(p.prices).toEqual([3, 3.5, 8]);
  });
});

describe('captive, BOOT, sensitivity, comparison and formatting', () => {
  it('group captive: savings with the configured exemptions; eligibility is conditional', () => {
    const r = captiveModel({ ...DEFAULT_CAPTIVE, crossSubsidySurchargePerKwh: 1.2, additionalSurchargePerKwh: 0.8, wheelingPerKwh: 0.5 });
    expect(r.eligible).toBe(true);
    close(r.landedCostPerKwh, 4.5 + 0.5); // CSS/AS exempt under the configured rule
    const failing = captiveModel({ ...DEFAULT_CAPTIVE, consumerEquityPct: 0.1, developerEquityPct: 0.9, crossSubsidySurchargePerKwh: 1.2 });
    expect(failing.eligible).toBe(false); close(failing.landedCostPerKwh, 4.5 + 1.2);
    expect(r.eligibilityNotes.join(' ')).toMatch(/does not establish captive status/);
  });
  it('BOOT: developer cash flows stop at transfer; consumer saves more after it', () => {
    const r = bootModel(DEFAULT_BOOT);
    expect(r.developer.rows).toHaveLength(15);
    expect(r.consumer[15].saving).toBeGreaterThan(r.consumer[14].saving);
  });
  it('tornado and scenarios move the metric the right way', () => {
    const run = (i: typeof DEFAULT_SOLAR) => solarModel(i).cf.metrics.projectIrr;
    const t = tornado(DEFAULT_SOLAR, run, [{ key: 'tariff', label: 'PPA tariff', apply: (i, f) => ({ ...i, ppaTariff: i.ppaTariff * f }) }, { key: 'capex', label: 'EPC', apply: (i, f) => ({ ...i, epcPerMwp: i.epcPerMwp * f }) }]);
    expect(t[0].high! > t[0].low! || t[0].key === 'capex').toBe(true);
    const s = scenarios(DEFAULT_SOLAR, [{ lever: { key: 't', label: 't', apply: (i, f) => ({ ...i, ppaTariff: i.ppaTariff * f }) }, better: 'higher' }]);
    expect(run(s.conservative)!).toBeLessThan(run(s.optimistic)!);
  });
  it('comparison highlights the best per metric, normalising by investment', () => {
    const c = compare([{ id: 'a', name: 'Solar', type: 'solar', values: { investment: 3.5e7, ebitda: 7e6, projectIrr: 0.14, exportMw: 1 } }, { id: 'b', name: 'Wind', type: 'wind', values: { investment: 7e7, ebitda: 1.2e7, projectIrr: 0.12, exportMw: 1 } }]);
    expect(c.best.projectIrr).toEqual(['a']); expect(c.best.investment).toEqual(['a']); expect(c.best.ebitda).toEqual(['b']);
    expect(c.best.ebitdaPerCrore).toEqual(['a']);
  });
  it('calculate() runs every calculator from defaults', () => {
    for (const t of ['solar', 'wind', 'bess', 'hybrid', 'solar_cost', 'loan', 'captive', 'boot'] as const) expect(calculate(t, structuredClone(DEFAULT_INPUTS[t]))).toBeTruthy();
  });
  it('formats lakh and crore', () => { expect(money(1.6425 * CRORE)).toBe('₹1.64 Cr'); expect(money(54.75 * LAKH)).toBe('₹54.75 L'); expect(money(-2.11 * LAKH)).toBe('−₹2.11 L'); });
  it('cash flow keeps revenue, gross margin, EBITDA and profit after financing distinct', () => {
    const c = cashflow({ years: 2, capex: 100, energySoldKwh: [10, 10], revenue: [50, 50], purchaseCost: [10, 10], opex: [5, 5], loan: { principal: 50, annualRate: 0.1, tenureYears: 2, frequency: 'annual' } });
    const r = c.rows[0];
    expect([r.revenue, r.grossMargin, r.ebitda]).toEqual([50, 40, 35]);
    close(r.interest, 5); close(r.profitAfterFinancing, 35 - 5 - 50);
  });
});
