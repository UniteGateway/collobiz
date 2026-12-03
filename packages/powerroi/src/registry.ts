/** One entry point per calculator, so the API, the web app and reports run exactly the same code. */
import { bessModel, DEFAULT_BESS, type BessInput } from './bess';
import { bootModel, captiveModel, DEFAULT_BOOT, DEFAULT_CAPTIVE, type BootInput, type CaptiveInput } from './commercial';
import { dispatch, type DispatchInput } from './dispatch';
import { amortise, compareTenures, type LoanInput } from './finance';
import { DEFAULT_SOLAR, DEFAULT_SOLAR_COST, DEFAULT_WIND, solarCost, solarModel, windModel, type SolarCostInput, type SolarInput, type WindInput } from './generation';
import { DEFAULT_HYBRID, hybridModel, type HybridInput } from './hybrid';

export const CALCULATORS = [
  { type: 'solar', name: 'Solar ROI', summary: 'EPC, PPA, captive and BOOT returns for a solar plant', accent: 'solar' },
  { type: 'wind', name: 'Wind ROI', summary: 'Generation from CUF, turbine cost and returns', accent: 'wind' },
  { type: 'bess', name: 'Standalone BESS', summary: 'Cycles, efficiency, charging sources, arbitrage and replacement', accent: 'bess' },
  { type: 'hybrid', name: 'Hybrid (Solar / Wind + BESS, RTC)', summary: 'Hour-by-hour energy balance, delivered CUF, consolidated returns', accent: 'hybrid' },
  { type: 'iex', name: 'IEX power trading', summary: 'Time-block charge and discharge from your price data', accent: 'bess' },
  { type: 'solar_cost', name: 'Solar generation cost', summary: 'Own solar cost per kWh, LCOE, delivered and after BESS losses', accent: 'solar' },
  { type: 'loan', name: 'Bank loan and EMI', summary: 'EMI, amortisation, moratorium and tenure comparison', accent: 'finance' },
  { type: 'captive', name: 'Captive and group captive', summary: 'Landed cost, consumer savings and developer returns', accent: 'solar' },
  { type: 'boot', name: 'BOOT, RESCO and leasing', summary: 'Developer returns to transfer and consumer savings for life', accent: 'finance' },
] as const;
export type CalculatorType = (typeof CALCULATORS)[number]['type'];

export const DEFAULT_LOAN: LoanInput = { principal: 3.2e7, annualRate: 0.09, tenureYears: 10, moratoriumMonths: 0, frequency: 'monthly', processingFeePct: 0 };
export const DEFAULT_DISPATCH: DispatchInput = { prices: [], blockHours: 1, usableKwh: 4500, pcsKw: 2250, chargeEff: Math.sqrt(0.9), dischargeEff: Math.sqrt(0.9), maxCyclesPerDay: 2,
  buyAdderPerKwh: 0, sellDeductionPerKwh: 0, degradationCostPerKwh: 0 };

export const DEFAULT_INPUTS: Record<CalculatorType, unknown> = {
  solar: DEFAULT_SOLAR, wind: DEFAULT_WIND, bess: DEFAULT_BESS, hybrid: DEFAULT_HYBRID, iex: DEFAULT_DISPATCH, solar_cost: DEFAULT_SOLAR_COST, loan: DEFAULT_LOAN, captive: DEFAULT_CAPTIVE, boot: DEFAULT_BOOT,
};

export function calculate(type: CalculatorType, input: unknown): unknown {
  switch (type) {
    case 'solar': return solarModel(input as SolarInput);
    case 'wind': return windModel(input as WindInput);
    case 'bess': return bessModel(input as BessInput);
    case 'hybrid': return hybridModel(input as HybridInput);
    case 'iex': return dispatch(input as DispatchInput);
    case 'solar_cost': return solarCost(input as SolarCostInput);
    case 'loan': { const l = input as LoanInput; return { schedule: amortise(l), tenures: compareTenures(l.principal, l.annualRate) }; }
    case 'captive': return captiveModel(input as CaptiveInput);
    case 'boot': return bootModel(input as BootInput);
  }
}

/** Headline numbers for the comparison dashboard and saved-project cards. */
export function summarise(type: CalculatorType, input: unknown, r: any): Record<string, number | null> {
  const cf = r?.cf ?? r?.developer;
  const m = cf?.metrics;
  const y1 = cf?.rows?.[0];
  const base: Record<string, number | null> = {
    investment: r?.capex ?? (input as any)?.investment ?? (input as any)?.capex ?? (input as any)?.developerCapex ?? null,
    grossRevenue: y1?.revenue ?? null, ebitda: y1?.ebitda ?? null, projectIrr: m?.projectIrr ?? null, equityIrr: m?.equityIrr ?? null, npv: m?.projectNpv ?? null,
    minDscr: m?.minDscr ?? null, monthlyEmi: cf?.loan?.instalment && ((input as any)?.financing?.frequency ?? 'monthly') === 'monthly' ? cf.loan.instalment : null,
    netCashflow: y1?.equityCashflow ?? null, paybackYears: m?.projectPaybackYears ?? null, lifetimeReturns: m?.lifetimeEquityCashflow ?? null,
    annualDeliveredKwh: y1?.energySoldKwh ?? null,
  };
  const i = input as any;
  if (type === 'solar') Object.assign(base, { exportMw: i.acMw, cuf: r.cufAcPct, generationCost: r.cost.withFinancing, sellingPrice: i.ppaTariff });
  if (type === 'wind') Object.assign(base, { exportMw: i.capacityMw, cuf: r.cufAcPct, generationCost: r.cost.withFinancing, sellingPrice: i.ppaTariff });
  if (type === 'bess') Object.assign(base, { exportMw: i.pcsMw, chargingCost: r.daily.weightedChargeTariff, sellingPrice: i.sellTariff, batteryReplacement: r.replacements.reduce((a: number, x: any) => a + x.cost, 0), investment: r.cf ? i.investment + i.gridConnectionCapex : null });
  if (type === 'hybrid') Object.assign(base, { exportMw: i.exportMw, cuf: r.deliveredCufPct, sellingPrice: i.tariff, batteryReplacement: i.bessReplacementYear ? i.bessReplacementCost : 0 });
  if (type === 'captive') Object.assign(base, { generationCost: r.landedCostPerKwh, sellingPrice: i.ppaTariff, investment: i.developerCapex });
  return base;
}
