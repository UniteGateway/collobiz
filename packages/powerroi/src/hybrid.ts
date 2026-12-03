/**
 * hybridEngine — Solar / Wind / Grid-IEX + BESS, simulated hour by hour on a typical day of each month.
 *
 * Rules: the battery is never a source of energy — it only shifts energy it was charged with (minus losses). Solar used
 * to charge the battery is not also counted as exported. Delivered CUF = energy delivered at the export point ÷
 * (export capacity × 8,760 h); a target CUF is compared, never assumed. DC-coupled storage can capture solar above the
 * inverter limit; AC-coupled storage cannot (that energy is clipped).
 * Consolidated accounting: own solar/wind cost enters through their capex, loans and O&M — not as an internal tariff.
 */
import { cashflow, DEFAULT_FINANCING, escalate, loanFor, type CashflowResult, type FinancingInput } from './cashflow';
import { degrade } from './generation';
import { CRORE, LAKH, type Issue } from './units';

export interface HybridInput {
  projectName?: string; currency?: string;
  solarMwp: number; solarAcMw: number; solarDailyYield: number; solarCostPerMwp: number; solarOmPerMwp: number; solarDegradationPct: number;
  /** Monthly multipliers on the daily yield (12 values, 1 = average). Use site data for seasonality. */
  solarMonthly: number[];
  windMw: number; windCuf: number; windCostPerMw: number; windOmPerMw: number;
  bessUsableMwh: number; bessPcsMw: number; bessRoundTrip: number; bessCost: number; bessOmPerYear: number; bessReplacementYear?: number | null; bessReplacementCost: number;
  coupling: 'dc' | 'ac';
  exportMw: number;                  // grid / contract export limit
  chargeFromRenewableSurplusOnly: boolean;   // true: battery takes only energy that cannot be exported
  shiftWindow: { chargeFrom: number; chargeTo: number; dischargeFrom: number; dischargeTo: number };
  gridCharging: { enabled: boolean; tariff: number; fromHour: number; toHour: number };
  tariff: number; tariffEscalationPct: number; targetCufPct?: number | null;
  otherCapex: number; lifetimeYears: number; financing: FinancingInput;
}

export const DEFAULT_HYBRID: HybridInput = {
  projectName: 'Solar + BESS hybrid', currency: 'INR', solarMwp: 2, solarAcMw: 1.6, solarDailyYield: 4.5, solarCostPerMwp: 3.5 * CRORE, solarOmPerMwp: 5 * LAKH, solarDegradationPct: 0.005,
  solarMonthly: Array(12).fill(1), windMw: 0, windCuf: 0.36, windCostPerMw: 7 * CRORE, windOmPerMw: 15 * LAKH,
  bessUsableMwh: 1, bessPcsMw: 0.5, bessRoundTrip: 0.9, bessCost: 0.9 * CRORE, bessOmPerYear: 1 * LAKH, bessReplacementYear: null, bessReplacementCost: 0,
  coupling: 'ac', exportMw: 1, chargeFromRenewableSurplusOnly: false, shiftWindow: { chargeFrom: 9, chargeTo: 16, dischargeFrom: 17, dischargeTo: 23 },
  gridCharging: { enabled: false, tariff: 3, fromHour: 0, toHour: 6 }, tariff: 4.75, tariffEscalationPct: 0, targetCufPct: 0.37, otherCapex: 0, lifetimeYears: 25, financing: { ...DEFAULT_FINANCING },
};

const DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
const inWin = (h: number, from: number, to: number) => (from <= to ? h >= from && h < to : h >= from || h < to);
/** Clear-day shape between 06:00 and 18:00 scaled so the day sums to `dailyKwhPerKwp` kWh per kWp. */
export function solarShape(dailyKwhPerKwp: number) {
  const raw = Array.from({ length: 24 }, (_, h) => (h >= 6 && h < 18 ? Math.sin((Math.PI * (h + 0.5 - 6)) / 12) : 0));
  const sum = raw.reduce((a, b) => a + b, 0);
  return raw.map((v) => (v / sum) * dailyKwhPerKwp);
}

export interface HybridHour { hour: number; solarKwh: number; windKwh: number; directExportKwh: number; chargeFromRenewableKwh: number; chargeFromGridKwh: number; dischargeKwh: number; deliveredKwh: number; clippedKwh: number; curtailedKwh: number; socKwh: number }
export interface HybridResult {
  issues: Issue[];
  typicalDay: HybridHour[];          // annual-average day (for the energy-flow diagram)
  year1: { solarKwh: number; windKwh: number; directExportKwh: number; bessChargeRenewableKwh: number; bessChargeGridKwh: number; bessDischargeKwh: number; deliveredKwh: number; clippedKwh: number; curtailedKwh: number; bessLossKwh: number; gridChargingCost: number };
  deliveredCufPct: number; targetCufPct: number | null; cufShortfallPct: number | null;
  capex: number; capexBreakdown: Record<string, number>;
  cf: CashflowResult;
}

export function hybridModel(x: HybridInput): HybridResult {
  const issues: Issue[] = [];
  if (!(x.exportMw > 0)) issues.push({ field: 'exportMw', severity: 'error', message: 'Export capacity must be more than zero' });
  if (x.solarMwp <= 0 && x.windMw <= 0 && !x.gridCharging.enabled) issues.push({ field: 'solarMwp', severity: 'error', message: 'Add solar, wind or grid charging — a battery alone generates nothing' });
  if (x.bessUsableMwh > 0 && !(x.bessPcsMw > 0)) issues.push({ field: 'bessPcsMw', severity: 'error', message: 'Battery PCS power must be more than zero' });
  if (x.bessRoundTrip <= 0 || x.bessRoundTrip > 1) issues.push({ field: 'bessRoundTrip', severity: 'error', message: 'Round-trip efficiency must be between 0% and 100%' });
  if (x.solarMonthly.length !== 12) issues.push({ field: 'solarMonthly', severity: 'error', message: 'Give 12 monthly solar factors' });
  const ηc = Math.sqrt(Math.max(0.01, x.bessRoundTrip)), ηd = ηc;
  const usable = x.bessUsableMwh * 1000, pcs = x.bessPcsMw * 1000, exp = x.exportMw * 1000, inv = x.solarAcMw * 1000;
  const windHour = x.windMw * 1000 * x.windCuf;
  const totals = { solarKwh: 0, windKwh: 0, directExportKwh: 0, bessChargeRenewableKwh: 0, bessChargeGridKwh: 0, bessDischargeKwh: 0, deliveredKwh: 0, clippedKwh: 0, curtailedKwh: 0, bessLossKwh: 0, gridChargingCost: 0 };
  const typical: HybridHour[] = Array.from({ length: 24 }, (_, h) => ({ hour: h, solarKwh: 0, windKwh: 0, directExportKwh: 0, chargeFromRenewableKwh: 0, chargeFromGridKwh: 0, dischargeKwh: 0, deliveredKwh: 0, clippedKwh: 0, curtailedKwh: 0, socKwh: 0 }));
  for (let m = 0; m < 12; m++) {
    const shape = solarShape(x.solarDailyYield * (x.solarMonthly[m] ?? 1));
    let soc = 0;
    // Two passes so the day starts with the state of charge it ends with (steady state).
    for (let pass = 0; pass < 2; pass++) {
      for (let h = 0; h < 24; h++) {
        const dc = shape[h] * x.solarMwp * 1000;
        const acOut = Math.min(dc, inv);
        const clip = dc - acOut;
        const renewable = acOut + windHour;
        let charge = 0, chargeGrid = 0, dis = 0, captureClip = 0;
        // 1) DC-coupled: energy above the inverter limit can go straight into the battery.
        if (x.coupling === 'dc' && clip > 0) { captureClip = Math.min(clip, pcs, (usable - soc) / ηc); soc += captureClip * ηc; }
        // 2) Inside the charge window the battery may take renewable energy first (time shift); otherwise it takes
        //    only what cannot be exported. Whatever is left is exported up to the limit; the rest is curtailed.
        const wantShift = !x.chargeFromRenewableSurplusOnly && inWin(h, x.shiftWindow.chargeFrom, x.shiftWindow.chargeTo);
        const pcsLeft = Math.max(0, pcs - captureClip);
        let direct: number;
        if (wantShift) {
          charge = Math.min(renewable, pcsLeft, (usable - soc) / ηc);
          direct = Math.min(renewable - charge, exp);
        } else {
          direct = Math.min(renewable, exp);
          charge = Math.min(renewable - direct, pcsLeft, (usable - soc) / ηc);
        }
        soc += charge * ηc;
        const curtailedFinal = Math.max(0, renewable - direct - charge);
        // 3) Grid / IEX charging in its window, within PCS headroom.
        if (x.gridCharging.enabled && inWin(h, x.gridCharging.fromHour, x.gridCharging.toHour)) { chargeGrid = Math.min(Math.max(0, pcs - charge - captureClip), (usable - soc) / ηc); soc += chargeGrid * ηc; }
        // 4) Discharge in the discharge window into the export headroom.
        if (inWin(h, x.shiftWindow.dischargeFrom, x.shiftWindow.dischargeTo)) { dis = Math.min(pcs, soc * ηd, Math.max(0, exp - direct)); soc -= dis / ηd; }
        if (pass === 1) {
          const d = DAYS[m];
          const delivered = direct + dis;
          totals.solarKwh += dc * d; totals.windKwh += windHour * d; totals.directExportKwh += direct * d; totals.bessChargeRenewableKwh += (charge + captureClip) * d;
          totals.bessChargeGridKwh += chargeGrid * d; totals.bessDischargeKwh += dis * d; totals.deliveredKwh += delivered * d;
          totals.clippedKwh += (clip - captureClip) * d; totals.curtailedKwh += curtailedFinal * d; totals.gridChargingCost += chargeGrid * d * x.gridCharging.tariff;
          const t = typical[h]; const w = d / 365;
          t.solarKwh += dc * w; t.windKwh += windHour * w; t.directExportKwh += direct * w; t.chargeFromRenewableKwh += (charge + captureClip) * w; t.chargeFromGridKwh += chargeGrid * w;
          t.dischargeKwh += dis * w; t.deliveredKwh += delivered * w; t.clippedKwh += (clip - captureClip) * w; t.curtailedKwh += curtailedFinal * w; t.socKwh += soc * w;
        }
      }
    }
  }
  totals.bessLossKwh = totals.bessChargeRenewableKwh + totals.bessChargeGridKwh - totals.bessDischargeKwh;
  const deliveredCuf = x.exportMw > 0 ? totals.deliveredKwh / (x.exportMw * 1000 * 8760) : 0;
  const target = x.targetCufPct ?? null;
  if (target != null && deliveredCuf + 1e-9 < target) issues.push({ field: 'targetCufPct', severity: 'warning', message: `Delivered CUF ${(deliveredCuf * 100).toFixed(1)}% is below the ${(target * 100).toFixed(1)}% target with this configuration` });

  const years = Math.round(x.lifetimeYears);
  const capexBreakdown = { Solar: x.solarMwp * x.solarCostPerMwp, Wind: x.windMw * x.windCostPerMw, BESS: x.bessCost, Other: x.otherCapex };
  const capex = Object.values(capexBreakdown).reduce((a, b) => a + b, 0);
  // Year-on-year: renewable part degrades with solar; the battery-shifted share follows the renewable energy available.
  const degr = degrade(1, x.solarDegradationPct, years);
  const delivered = degr.map((f) => totals.deliveredKwh * (x.solarMwp > 0 ? f : 1));
  const revenue = delivered.map((d, i) => d * x.tariff * Math.pow(1 + x.tariffEscalationPct, i));
  const purchase = Array(years).fill(totals.gridChargingCost);
  const opex = escalate(x.solarMwp * x.solarOmPerMwp + x.windMw * x.windOmPerMw + x.bessOmPerYear, 0, years);
  const replacement = Array.from({ length: years }, (_, i) => (x.bessReplacementYear && i + 1 === x.bessReplacementYear ? x.bessReplacementCost : 0));
  if (x.bessUsableMwh > 0 && years > 12 && !x.bessReplacementYear) issues.push({ field: 'bessReplacementYear', severity: 'warning', message: 'No battery replacement is planned within the project life — enter a replacement year and cost' });
  const cf = cashflow({ years, capex, energySoldKwh: delivered, revenue, purchaseCost: purchase, opex, replacement, loan: loanFor(capex, x.financing), taxRate: x.financing.taxRate, discountRate: x.financing.discountRate });
  return { issues, typicalDay: typical, year1: totals, deliveredCufPct: deliveredCuf, targetCufPct: target, cufShortfallPct: target != null ? Math.max(0, target - deliveredCuf) : null, capex, capexBreakdown, cf };
}
