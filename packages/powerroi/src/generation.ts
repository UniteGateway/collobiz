/**
 * degradationEngine, solarEngine, windEngine, lcoeEngine.
 *
 * Solar annual kWh = MWp × 1,000 × daily yield (kWh/kWp) × 365; year t = year 1 × (1 − degradation)^(t − 1).
 * Wind annual kWh = MW × 1,000 × 8,760 × CUF (CUF as a decimal).
 * Undiscounted average generation cost = lifetime spend ÷ lifetime generation; discounted LCOE = PV(unlevered costs) ÷
 * PV(generation). The two are never mixed.
 */
import { cashflow, DEFAULT_FINANCING, escalate, loanFor, type CashflowResult, type FinancingInput } from './cashflow';
import { amortise } from './finance';
import { CRORE, LAKH, type Issue } from './units';

/** Year-by-year output after degradation: base × (1 − d)^(t−1). */
export const degrade = (yearOne: number, rate: number, years: number) => Array.from({ length: years }, (_, i) => yearOne * Math.pow(1 - rate, i));

export interface SolarInput {
  projectName?: string; country?: string; state?: string; location?: string; currency?: string;
  dcMwp: number; acMw: number;
  epcPerMwp: number;                // ₹ per MWp (DC)
  landCost: number; transmissionCost: number; evacuationCharges: number; approvalCharges: number;
  gstPctOnEpc: number;              // 0..1 (0 when the EPC price already includes GST)
  /** Either a daily yield (kWh/kWp/day) or a CUF on AC capacity; the yield is used unless cufAcPct is set. */
  dailyYieldKwhPerKwp: number; cufAcPct?: number | null;
  degradationPct: number;           // 0..1 per year
  lifetimeYears: number;
  omPerMwpPerYear: number; omEscalationPct: number;
  inverterReplacementCost: number; inverterReplacementYear: number;
  ppaTariff: number; tariffEscalationPct: number;
  openAccessChargesPerKwh: number;  // charges borne by the seller, per kWh delivered
  transmissionLossPct: number;      // 0..1
  curtailmentPct: number;           // 0..1
  financing: FinancingInput;
}

export const DEFAULT_SOLAR: SolarInput = {
  projectName: 'Solar project', currency: 'INR', dcMwp: 1, acMw: 1, epcPerMwp: 3.5 * CRORE, landCost: 0, transmissionCost: 0, evacuationCharges: 0, approvalCharges: 0, gstPctOnEpc: 0,
  dailyYieldKwhPerKwp: 4.5, cufAcPct: null, degradationPct: 0.005, lifetimeYears: 25, omPerMwpPerYear: 5 * LAKH, omEscalationPct: 0, inverterReplacementCost: 0, inverterReplacementYear: 12,
  ppaTariff: 4.5, tariffEscalationPct: 0, openAccessChargesPerKwh: 0, transmissionLossPct: 0, curtailmentPct: 0, financing: { ...DEFAULT_FINANCING },
};

export function validateSolar(s: SolarInput): Issue[] {
  const out: Issue[] = [];
  if (!(s.dcMwp > 0)) out.push({ field: 'dcMwp', severity: 'error', message: 'DC capacity must be more than zero' });
  if (!(s.acMw > 0)) out.push({ field: 'acMw', severity: 'error', message: 'AC capacity must be more than zero' });
  if (s.dcMwp > 0 && s.acMw > 0 && (s.dcMwp / s.acMw > 1.6 || s.dcMwp / s.acMw < 0.9)) out.push({ field: 'acMw', severity: 'warning', message: `DC/AC ratio ${(s.dcMwp / s.acMw).toFixed(2)} is outside the usual 1.0–1.5 range` });
  if (s.dailyYieldKwhPerKwp < 0 || s.dailyYieldKwhPerKwp > 8) out.push({ field: 'dailyYieldKwhPerKwp', severity: 'error', message: 'Daily yield must be between 0 and 8 kWh/kWp' });
  if (s.cufAcPct != null && (s.cufAcPct < 0 || s.cufAcPct > 0.45)) out.push({ field: 'cufAcPct', severity: 'error', message: 'Solar CUF must be between 0% and 45%' });
  for (const k of ['degradationPct', 'transmissionLossPct', 'curtailmentPct', 'gstPctOnEpc'] as const) if (s[k] < 0 || s[k] >= 1) out.push({ field: k, severity: 'error', message: 'Must be between 0% and 100%' });
  if (!(s.lifetimeYears >= 1 && s.lifetimeYears <= 40)) out.push({ field: 'lifetimeYears', severity: 'error', message: 'Project life must be 1–40 years' });
  out.push(...validateFinancing(s.financing));
  return out;
}
export function validateFinancing(f: FinancingInput): Issue[] {
  const out: Issue[] = [];
  if (f.equityPct < 0 || f.equityPct > 1) out.push({ field: 'financing.equityPct', severity: 'error', message: 'Equity must be 0–100%' });
  if (f.interestRate < 0 || f.interestRate > 0.5) out.push({ field: 'financing.interestRate', severity: 'error', message: 'Interest rate must be 0–50%' });
  if (f.equityPct < 1 && !(f.tenureYears >= 1 && f.tenureYears <= 30)) out.push({ field: 'financing.tenureYears', severity: 'error', message: 'Loan tenure must be 1–30 years' });
  return out;
}

export interface GenerationModelResult {
  issues: Issue[];
  capex: number; capexBreakdown: Record<string, number>;
  generationKwh: number[];          // gross, after degradation
  deliveredKwh: number[];           // after curtailment and losses, sold
  daily: { generationKwh: number; deliveredKwh: number }; monthlyAvgKwh: number;
  lifetimeGenerationKwh: number;
  cost: { withoutFinancing: number; withFinancing: number; discountedLcoe: number; note: string };
  cufAcPct: number;
  cf: CashflowResult;
}

function generationModel(o: { issues: Issue[]; capex: number; capexBreakdown: Record<string, number>; years: number; gen: number[]; lossFactor: number; tariff: number; tariffEsc: number;
  sellerChargesPerKwh: number; opex: number[]; replacement: number[]; financing: FinancingInput; acMw: number }): GenerationModelResult {
  const delivered = o.gen.map((g) => g * o.lossFactor);
  const revenue = delivered.map((d, i) => d * o.tariff * Math.pow(1 + o.tariffEsc, i));
  const purchase = delivered.map((d) => d * o.sellerChargesPerKwh);
  const loan = loanFor(o.capex, o.financing);
  const cf = cashflow({ years: o.years, capex: o.capex, energySoldKwh: delivered, revenue, purchaseCost: purchase, opex: o.opex, replacement: o.replacement, loan, taxRate: o.financing.taxRate, discountRate: o.financing.discountRate });
  const lifetimeGen = o.gen.reduce((a, b) => a + b, 0);
  const spend = o.capex + o.opex.reduce((a, b) => a + b, 0) + o.replacement.reduce((a, b) => a + b, 0);
  const interest = cf.loan?.totalInterest ?? 0;
  const r = o.financing.discountRate ?? 0.1;
  const pvCost = o.capex + o.opex.reduce((a, c, i) => a + (c + (o.replacement[i] ?? 0)) / Math.pow(1 + r, i + 1), 0);
  const pvGen = o.gen.reduce((a, g, i) => a + g / Math.pow(1 + r, i + 1), 0);
  return {
    issues: o.issues, capex: o.capex, capexBreakdown: o.capexBreakdown, generationKwh: o.gen, deliveredKwh: delivered,
    daily: { generationKwh: o.gen[0] / 365, deliveredKwh: delivered[0] / 365 }, monthlyAvgKwh: o.gen[0] / 12, lifetimeGenerationKwh: lifetimeGen,
    cost: { withoutFinancing: lifetimeGen > 0 ? spend / lifetimeGen : 0, withFinancing: lifetimeGen > 0 ? (spend + interest + (cf.loan?.processingFee ?? 0)) / lifetimeGen : 0,
      discountedLcoe: pvGen > 0 ? pvCost / pvGen : 0,
      note: 'Average generation cost = lifetime spend ÷ lifetime generation (undiscounted). Discounted LCOE = present value of costs ÷ present value of generation. They answer different questions and are not mixed.' },
    cufAcPct: o.acMw > 0 ? o.gen[0] / (o.acMw * 1000 * 8760) : 0,
    cf,
  };
}

export function solarModel(s: SolarInput): GenerationModelResult {
  const issues = validateSolar(s);
  const years = Math.round(s.lifetimeYears);
  const epc = s.dcMwp * s.epcPerMwp;
  const capexBreakdown = { EPC: epc, 'GST on EPC': epc * s.gstPctOnEpc, Land: s.landCost, 'Transmission infrastructure': s.transmissionCost, 'Evacuation charges': s.evacuationCharges, 'Approvals': s.approvalCharges };
  const capex = Object.values(capexBreakdown).reduce((a, b) => a + b, 0);
  const year1 = s.cufAcPct != null ? s.acMw * 1000 * 8760 * s.cufAcPct : s.dcMwp * 1000 * s.dailyYieldKwhPerKwp * 365;
  const gen = degrade(Math.max(0, year1), s.degradationPct, years);
  const replacement = Array.from({ length: years }, (_, i) => (i + 1 === Math.round(s.inverterReplacementYear) ? s.inverterReplacementCost : 0));
  return generationModel({ issues, capex, capexBreakdown, years, gen, lossFactor: (1 - s.curtailmentPct) * (1 - s.transmissionLossPct), tariff: s.ppaTariff, tariffEsc: s.tariffEscalationPct,
    sellerChargesPerKwh: s.openAccessChargesPerKwh, opex: escalate(s.dcMwp * s.omPerMwpPerYear, s.omEscalationPct, years), replacement, financing: s.financing, acMw: s.acMw });
}

export interface WindInput {
  projectName?: string; currency?: string;
  capacityMw: number; investmentPerMw: number; landAndOtherCapex: number;
  /** Turbine details are recorded for the report; generation comes from the CUF you enter (a power curve and site wind data are needed to derive it). */
  turbineMw?: number; hubHeightM?: number; meanWindSpeedMs?: number;
  cufPct: number; availabilityPct: number; degradationPct: number; gridLossPct: number;
  lifetimeYears: number; omPerMwPerYear: number; omEscalationPct: number;
  ppaTariff: number; tariffEscalationPct: number; financing: FinancingInput;
}
export const DEFAULT_WIND: WindInput = {
  projectName: 'Wind project', currency: 'INR', capacityMw: 1, investmentPerMw: 7 * CRORE, landAndOtherCapex: 0, cufPct: 0.36, availabilityPct: 1, degradationPct: 0, gridLossPct: 0,
  lifetimeYears: 25, omPerMwPerYear: 15 * LAKH, omEscalationPct: 0, ppaTariff: 4.5, tariffEscalationPct: 0, financing: { ...DEFAULT_FINANCING },
};
export function windModel(w: WindInput): GenerationModelResult {
  const issues: Issue[] = [];
  if (!(w.capacityMw > 0)) issues.push({ field: 'capacityMw', severity: 'error', message: 'Capacity must be more than zero' });
  if (w.cufPct < 0 || w.cufPct > 0.6) issues.push({ field: 'cufPct', severity: 'error', message: 'Wind CUF must be between 0% and 60%' });
  if (w.availabilityPct <= 0 || w.availabilityPct > 1) issues.push({ field: 'availabilityPct', severity: 'error', message: 'Availability must be 1–100%' });
  issues.push(...validateFinancing(w.financing));
  const years = Math.round(w.lifetimeYears);
  const capexBreakdown = { 'Turbines and balance of plant': w.capacityMw * w.investmentPerMw, 'Land and other': w.landAndOtherCapex };
  const capex = capexBreakdown['Turbines and balance of plant'] + w.landAndOtherCapex;
  const year1 = Math.max(0, w.capacityMw) * 1000 * 8760 * w.cufPct * w.availabilityPct;
  return generationModel({ issues, capex, capexBreakdown, years, gen: degrade(year1, w.degradationPct, years), lossFactor: 1 - w.gridLossPct, tariff: w.ppaTariff, tariffEsc: w.tariffEscalationPct,
    sellerChargesPerKwh: 0, opex: escalate(w.capacityMw * w.omPerMwPerYear, w.omEscalationPct, years), replacement: Array(years).fill(0), financing: w.financing, acMw: w.capacityMw });
}

/** Own solar generation cost, the delivered charging cost and the cost after BESS losses; plus solar needed for a BESS. */
export interface SolarCostInput {
  mwp: number; investmentPerMwp: number; dailyKwhPerMwp: number; degradationPct: number; years: number; omPerMwpPerYear: number; omEscalationPct: number;
  financing: FinancingInput;
  deliveryLossPct: number; deliveryChargesPerKwh: number;   // to get solar to the battery (wheeling, OA, losses)
  bessRoundTrip: number;                                    // e.g. 0.9
  /** Daily BESS charging need (kWh) to size the solar plant. */
  bessDailyChargeKwh?: number; worstMonthFactor?: number; chargingWindowShare?: number;
}
export const DEFAULT_SOLAR_COST: SolarCostInput = { mwp: 1, investmentPerMwp: 3.5 * CRORE, dailyKwhPerMwp: 4500, degradationPct: 0.005, years: 25, omPerMwpPerYear: 5 * LAKH, omEscalationPct: 0,
  financing: { ...DEFAULT_FINANCING }, deliveryLossPct: 0, deliveryChargesPerKwh: 0, bessRoundTrip: 0.9, bessDailyChargeKwh: 10000, worstMonthFactor: 0.8, chargingWindowShare: 1 };

export function solarCost(s: SolarCostInput) {
  const years = Math.round(s.years);
  const gen = degrade(s.mwp * s.dailyKwhPerMwp * 365, s.degradationPct, years);
  const capex = s.mwp * s.investmentPerMwp;
  const opex = escalate(s.mwp * s.omPerMwpPerYear, s.omEscalationPct, years);
  const lifetime = gen.reduce((a, b) => a + b, 0);
  const loan = loanFor(capex, s.financing);
  const interest = loan ? amortise(loan).totalInterest : 0;
  const r = s.financing.discountRate ?? 0.1;
  const spend = capex + opex.reduce((a, b) => a + b, 0);
  const withoutFinancing = lifetime > 0 ? spend / lifetime : 0;
  const withFinancing = lifetime > 0 ? (spend + interest) / lifetime : 0;
  const pvCost = capex + opex.reduce((a, c, i) => a + c / Math.pow(1 + r, i + 1), 0);
  const pvGen = gen.reduce((a, g, i) => a + g / Math.pow(1 + r, i + 1), 0);
  const lcoe = pvGen > 0 ? pvCost / pvGen : 0;
  const delivered = s.deliveryLossPct < 1 ? (withFinancing + s.deliveryChargesPerKwh) / (1 - s.deliveryLossPct) : Infinity;
  const afterBess = s.bessRoundTrip > 0 ? delivered / s.bessRoundTrip : Infinity;
  // Sizing: worst month and the share of the day's solar that falls inside the charging window both reduce what is usable.
  const usablePerMwp = s.dailyKwhPerMwp * (s.worstMonthFactor ?? 1) * (s.chargingWindowShare ?? 1) * (1 - s.deliveryLossPct);
  const mwpForBess = s.bessDailyChargeKwh && usablePerMwp > 0 ? s.bessDailyChargeKwh / usablePerMwp : null;
  return {
    generationKwh: gen, lifetimeGenerationKwh: lifetime, capex, lifetimeOpex: opex.reduce((a, b) => a + b, 0), loanInterest: interest,
    costPerKwh: { withoutFinancing, withFinancing, discountedLcoe: lcoe, deliveredToBattery: delivered, afterBessLosses: afterBess },
    mwpForBess, note: 'Generation cost uses undiscounted lifetime totals; discounted LCOE uses present values. In a consolidated solar + BESS model, own solar is not charged again at this cost — its capex, loan and O&M are already in the cash flow.',
  };
}
