/**
 * bessEngine, chargingCostEngine — standalone battery economics with explicit ageing and replacement.
 *
 * Daily discharge = usable discharge kWh × equivalent cycles per day.
 * Daily charging requirement = daily discharge ÷ round-trip efficiency (plus auxiliary consumption).
 * Daily sales revenue = daily discharge × selling tariff.
 * Daily charging expense = Σ (energy from each source × its delivered charging tariff).
 * Annual operating margin = revenue − charging − O&M − other operating costs; annual ROI = margin ÷ investment;
 * simple payback = investment ÷ annual operating margin.
 * The battery never "generates" energy: everything it sells was bought or produced elsewhere first.
 */
import { cashflow, DEFAULT_FINANCING, escalate, loanFor, type CashflowResult, type FinancingInput } from './cashflow';
import { CRORE, LAKH, type Issue } from './units';

export type ChargingKind = 'own_solar' | 'third_party_solar' | 'captive_solar' | 'group_captive_solar' | 'own_wind' | 'third_party_wind' | 'iex' | 'other_exchange' | 'discom_grid' | 'surplus_industrial' | 'other_renewable';
export const CHARGING_KINDS: Record<ChargingKind, string> = {
  own_solar: 'Own solar plant', third_party_solar: 'Third-party solar', captive_solar: 'Captive solar', group_captive_solar: 'Group-captive solar', own_wind: 'Own wind plant',
  third_party_wind: 'Third-party wind', iex: 'IEX', other_exchange: 'Other power exchange', discom_grid: 'DISCOM grid', surplus_industrial: 'Surplus industrial generation', other_renewable: 'Other renewable source',
};

export interface ChargingSource {
  name: string; kind: ChargingKind;
  /** Share of the charging need this source should cover (0..1). Leave all shares empty to fill cheapest-first. */
  share?: number | null;
  powerKw?: number | null;
  availableKwhPerDay?: number | null;   // null = no limit stated
  tariff: number;                       // ₹/kWh at the source
  lossPct?: number; wheelingPerKwh?: number; openAccessPerKwh?: number; exchangeFeePerKwh?: number;
  startHour?: number; endHour?: number; availableDays?: number; seasonal?: string;
}

/** Delivered cost at the battery: (tariff + wheeling + open access + exchange fee) ÷ (1 − losses). */
export const deliveredTariff = (s: ChargingSource) => {
  const loss = Math.min(0.99, Math.max(0, s.lossPct ?? 0));
  return (s.tariff + (s.wheelingPerKwh ?? 0) + (s.openAccessPerKwh ?? 0) + (s.exchangeFeePerKwh ?? 0)) / (1 - loss);
};

export interface ChargingPlan { allocations: { name: string; kind: ChargingKind; kwh: number; deliveredTariff: number; cost: number }[]; totalKwh: number; totalCost: number; weightedTariff: number; shortfallKwh: number; issues: Issue[] }

/** Splits a daily charging need across sources (by stated shares, else cheapest delivered cost first) and prices it. */
export function planCharging(needKwh: number, sources: ChargingSource[]): ChargingPlan {
  const issues: Issue[] = [];
  const cap = (s: ChargingSource) => {
    const window = s.powerKw && s.startHour != null && s.endHour != null ? s.powerKw * (((s.endHour - s.startHour) + 24) % 24 || 24) : Infinity;
    return Math.min(s.availableKwhPerDay ?? Infinity, window);
  };
  const withShares = sources.some((s) => s.share != null && s.share > 0);
  const alloc = sources.map((s) => ({ s, kwh: 0 }));
  if (withShares) {
    const total = sources.reduce((a, s) => a + (s.share ?? 0), 0);
    if (Math.abs(total - 1) > 0.001) issues.push({ field: 'charging.share', severity: 'warning', message: `Charging shares add up to ${(total * 100).toFixed(0)}%; they are scaled to 100%` });
    for (const a of alloc) a.kwh = Math.min(cap(a.s), total > 0 ? needKwh * (a.s.share ?? 0) / total : 0);
  } else {
    let left = needKwh;
    for (const a of [...alloc].sort((x, y) => deliveredTariff(x.s) - deliveredTariff(y.s))) { a.kwh = Math.min(cap(a.s), left); left -= a.kwh; }
  }
  const totalKwh = alloc.reduce((t, a) => t + a.kwh, 0);
  const shortfall = Math.max(0, needKwh - totalKwh);
  if (shortfall > 1e-6) issues.push({ field: 'charging', severity: 'error', message: `Charging sources cover only ${Math.round(totalKwh).toLocaleString('en-IN')} of ${Math.round(needKwh).toLocaleString('en-IN')} kWh a day — add a source or raise availability` });
  if (!sources.length && needKwh > 0) issues.push({ field: 'charging', severity: 'error', message: 'Add at least one charging source' });
  const allocations = alloc.filter((a) => a.kwh > 0).map((a) => ({ name: a.s.name, kind: a.s.kind, kwh: a.kwh, deliveredTariff: deliveredTariff(a.s), cost: a.kwh * deliveredTariff(a.s) }));
  const totalCost = allocations.reduce((t, a) => t + a.cost, 0);
  return { allocations, totalKwh, totalCost, weightedTariff: totalKwh > 0 ? totalCost / totalKwh : 0, shortfallKwh: shortfall, issues };
}

export interface BessInput {
  projectName?: string; currency?: string;
  chemistry: 'LFP' | 'NMC' | 'Sodium-ion' | 'Other';
  investment: number;                  // battery + PCS + EMS + installation
  ratedMwh: number; depthOfDischarge: number;      // usable = rated × DoD, unless usableMwh is set
  usableMwh?: number | null;           // usable discharge energy per cycle (MWh)
  pcsMw: number;
  socMin?: number; socMax?: number;
  chargeEff?: number | null; dischargeEff?: number | null; roundTripEff: number;  // round trip used unless both one-way set
  cyclesPerDay: number; annualCycleLimit?: number | null; operatingDays: number;
  sellTariff: number; sellTariffEscalationPct: number;
  charging: ChargingSource[];
  auxPct: number;                      // auxiliary consumption, share of discharged energy taken from the grid
  calendarFadePct: number;             // capacity lost per year from age
  cycleFadePctPer1000: number;         // capacity lost per 1,000 full cycles
  endOfLifePct: number;                // replace when usable capacity falls below this share of new
  replacementCost: number;             // cost of one replacement (or augmentation back to 100%)
  replacementYear?: number | null;     // force a replacement year; otherwise by end-of-life
  warrantyYears: number; warrantyCycles?: number | null;
  omPerYear: number; omEscalationPct: number; insurancePerYear: number; emsPerYear: number; gridConnectionCapex: number;
  lifetimeYears: number;
  financing: FinancingInput;
}

export const DEFAULT_BESS: BessInput = {
  projectName: 'Standalone BESS', currency: 'INR', chemistry: 'LFP', investment: 4 * CRORE, ratedMwh: 5, depthOfDischarge: 0.9, usableMwh: 4.5, pcsMw: 2.25, socMin: 0.05, socMax: 0.95,
  chargeEff: null, dischargeEff: null, roundTripEff: 0.9, cyclesPerDay: 2, annualCycleLimit: null, operatingDays: 365, sellTariff: 5, sellTariffEscalationPct: 0,
  charging: [{ name: 'IEX / grid', kind: 'iex', tariff: 3 }],
  auxPct: 0, calendarFadePct: 0, cycleFadePctPer1000: 0, endOfLifePct: 0.7, replacementCost: 0, replacementYear: null, warrantyYears: 10, warrantyCycles: null,
  omPerYear: 4 * LAKH, omEscalationPct: 0, insurancePerYear: 0, emsPerYear: 0, gridConnectionCapex: 0, lifetimeYears: 15, financing: { ...DEFAULT_FINANCING },
};

export interface BessResult {
  issues: Issue[];
  usableKwh: number; roundTrip: number; durationHours: number;
  daily: { dischargeKwh: number; chargeKwh: number; chargingCost: number; revenue: number; margin: number; weightedChargeTariff: number };
  annual: { dischargeKwh: number; revenue: number; chargingCost: number; marginBeforeOm: number; operatingCosts: number; marginAfterOm: number; roiBeforeOm: number | null; roiAfterOm: number | null; simplePaybackBeforeOm: number | null; simplePaybackAfterOm: number | null };
  chargingPlan: ChargingPlan;
  capacityByYear: number[];            // share of new usable capacity at the start of each year
  replacements: { year: number; cost: number; reason: string }[];
  breakEvenSellTariff: number;         // tariff at which year-1 margin after O&M is zero
  cf: CashflowResult;
}

export function bessModel(b: BessInput): BessResult {
  const issues: Issue[] = [];
  const usableKwh = (b.usableMwh != null && b.usableMwh > 0 ? b.usableMwh : b.ratedMwh * b.depthOfDischarge) * 1000;
  const rt = b.chargeEff && b.dischargeEff ? b.chargeEff * b.dischargeEff : b.roundTripEff;
  if (!(usableKwh > 0)) issues.push({ field: 'usableMwh', severity: 'error', message: 'Usable capacity must be more than zero' });
  if (b.usableMwh && b.ratedMwh && b.usableMwh > b.ratedMwh) issues.push({ field: 'usableMwh', severity: 'error', message: 'Usable energy cannot exceed rated (nominal) capacity' });
  if (!(rt > 0 && rt <= 1)) issues.push({ field: 'roundTripEff', severity: 'error', message: 'Round-trip efficiency must be between 0% and 100%' });
  if (b.cyclesPerDay < 0) issues.push({ field: 'cyclesPerDay', severity: 'error', message: 'Cycles cannot be negative' });
  const duration = b.pcsMw > 0 ? usableKwh / (b.pcsMw * 1000) : Infinity;
  if (!(b.pcsMw > 0)) issues.push({ field: 'pcsMw', severity: 'error', message: 'PCS (inverter) power must be more than zero' });
  else if (b.cyclesPerDay * duration * (1 + 1 / Math.max(rt, 0.01)) > 24) issues.push({ field: 'cyclesPerDay', severity: 'error', message: `${b.cyclesPerDay} cycles a day need more than 24 hours of charging and discharging at ${b.pcsMw} MW PCS` });
  const cyclesYear = Math.min(b.cyclesPerDay * b.operatingDays, b.annualCycleLimit ?? Infinity);
  if (b.annualCycleLimit && b.cyclesPerDay * b.operatingDays > b.annualCycleLimit) issues.push({ field: 'annualCycleLimit', severity: 'warning', message: `Cycles capped at ${b.annualCycleLimit} a year by the warranty limit` });
  if (b.warrantyCycles && cyclesYear * b.warrantyYears > b.warrantyCycles) issues.push({ field: 'warrantyCycles', severity: 'warning', message: 'Planned cycling exceeds the warranty cycle count within the warranty period' });

  // Year 1 energy balance.
  const dischargeDay = usableKwh * (cyclesYear / Math.max(1, b.operatingDays));
  const chargeDay = rt > 0 ? dischargeDay / rt + dischargeDay * b.auxPct : 0;
  const plan = planCharging(chargeDay, b.charging);
  issues.push(...plan.issues);
  const revenueDay = dischargeDay * b.sellTariff;
  const chargeCostDay = plan.totalCost + plan.weightedTariff * plan.shortfallKwh; // shortfall priced at the average so the margin is not overstated
  const opexBase = b.omPerYear + b.insurancePerYear + b.emsPerYear;

  // Ageing: capacity at the start of each year; replace at end of life or the forced year.
  const years = Math.round(b.lifetimeYears);
  const capacityByYear: number[] = []; const replacements: { year: number; cost: number; reason: string }[] = [];
  let cap = 1;
  for (let y = 1; y <= years; y++) {
    if (b.replacementYear && y === b.replacementYear) { replacements.push({ year: y, cost: b.replacementCost, reason: 'Planned replacement' }); cap = 1; }
    else if (cap < b.endOfLifePct) { replacements.push({ year: y, cost: b.replacementCost, reason: `Capacity below ${(b.endOfLifePct * 100).toFixed(0)}%` }); cap = 1; }
    capacityByYear.push(cap);
    cap -= b.calendarFadePct + (b.cycleFadePctPer1000 * cyclesYear) / 1000;
  }
  if (replacements.some((r) => r.cost <= 0)) issues.push({ field: 'replacementCost', severity: 'warning', message: 'A battery replacement falls inside the project life but its cost is zero — enter the expected replacement or augmentation cost' });
  if (b.calendarFadePct === 0 && b.cycleFadePctPer1000 === 0) issues.push({ field: 'calendarFadePct', severity: 'warning', message: 'No battery degradation entered — results assume the battery never ages. Enter calendar and cycle fade from the warranty.' });

  const discharge = capacityByYear.map((c) => dischargeDay * c * b.operatingDays);
  const revenue = discharge.map((d, i) => d * b.sellTariff * Math.pow(1 + b.sellTariffEscalationPct, i));
  const purchase = discharge.map((d) => (dischargeDay > 0 ? (d / (dischargeDay * b.operatingDays)) * chargeCostDay * b.operatingDays : 0));
  const opex = escalate(opexBase, b.omEscalationPct, years);
  const replacementSeries = Array.from({ length: years }, (_, i) => replacements.filter((r) => r.year === i + 1).reduce((a, r) => a + r.cost, 0));
  const capex = b.investment + b.gridConnectionCapex;
  const cf = cashflow({ years, capex, energySoldKwh: discharge, revenue, purchaseCost: purchase, opex, replacement: replacementSeries, loan: loanFor(capex, b.financing), taxRate: b.financing.taxRate, discountRate: b.financing.discountRate });

  const annualRevenue = revenueDay * b.operatingDays, annualCharge = chargeCostDay * b.operatingDays;
  const marginBefore = annualRevenue - annualCharge, marginAfter = marginBefore - opexBase;
  const annualDischarge = dischargeDay * b.operatingDays;
  return {
    issues, usableKwh, roundTrip: rt, durationHours: duration,
    daily: { dischargeKwh: dischargeDay, chargeKwh: chargeDay, chargingCost: chargeCostDay, revenue: revenueDay, margin: revenueDay - chargeCostDay, weightedChargeTariff: plan.weightedTariff },
    annual: { dischargeKwh: annualDischarge, revenue: annualRevenue, chargingCost: annualCharge, marginBeforeOm: marginBefore, operatingCosts: opexBase, marginAfterOm: marginAfter,
      roiBeforeOm: capex > 0 ? marginBefore / capex : null, roiAfterOm: capex > 0 ? marginAfter / capex : null,
      simplePaybackBeforeOm: marginBefore > 0 ? capex / marginBefore : null, simplePaybackAfterOm: marginAfter > 0 ? capex / marginAfter : null },
    chargingPlan: plan, capacityByYear, replacements,
    breakEvenSellTariff: annualDischarge > 0 ? (annualCharge + opexBase) / annualDischarge : 0,
    cf,
  };
}
