/**
 * Captive, group-captive, third-party open access, behind-the-meter, net metering, BOOT / RESCO / leasing.
 * All regulatory charges are inputs. Eligibility (e.g. group-captive 26% equity and 51% consumption) is checked against
 * the rules you configure — it is a calculation aid, not a legal determination for any state.
 */
import { cashflow, DEFAULT_FINANCING, escalate, loanFor, type CashflowResult, type FinancingInput } from './cashflow';
import { degrade } from './generation';
import { CRORE, LAKH, type Issue } from './units';

export type SupplyMode = 'captive' | 'group_captive' | 'third_party_oa' | 'behind_the_meter' | 'zero_export' | 'net_metering';
export const SUPPLY_MODES: Record<SupplyMode, string> = { captive: 'Captive', group_captive: 'Group captive', third_party_oa: 'Third-party open access', behind_the_meter: 'Behind the meter', zero_export: 'Zero export', net_metering: 'Net metering' };

export interface CaptiveInput {
  mode: SupplyMode;
  annualConsumptionKwh: number;        // consumer's total annual use
  suppliedKwh: number;                 // from the renewable plant, year 1
  discomTariff: number;                // present landed DISCOM energy rate (₹/kWh)
  ppaTariff: number;                   // tariff paid to the developer
  transmissionPerKwh: number; wheelingPerKwh: number; crossSubsidySurchargePerKwh: number; additionalSurchargePerKwh: number;
  bankingChargePct: number;            // share of energy charged for banking
  electricityDutyPerKwh: number;
  lossPct: number;                     // transmission + wheeling losses
  consumerEquityPct: number; developerEquityPct: number;
  /** Your jurisdiction's rules — edit to match the state regulation you rely on. */
  rules: { minCaptiveEquityPct: number; minConsumptionSharePct: number; captiveExemptFromCss: boolean; captiveExemptFromAs: boolean };
  consumptionByCaptiveUsersPct: number;  // share of plant output consumed by the captive users
  years: number; tariffEscalationPct: number; discomEscalationPct: number;
  /** Developer economics (for the developer's IRR). */
  developerCapex: number; developerOmPerYear: number; degradationPct: number; financing: FinancingInput;
}

export const DEFAULT_CAPTIVE: CaptiveInput = {
  mode: 'group_captive', annualConsumptionKwh: 2_000_000, suppliedKwh: 1_642_500, discomTariff: 8, ppaTariff: 4.5, transmissionPerKwh: 0, wheelingPerKwh: 0, crossSubsidySurchargePerKwh: 0, additionalSurchargePerKwh: 0,
  bankingChargePct: 0, electricityDutyPerKwh: 0, lossPct: 0, consumerEquityPct: 0.26, developerEquityPct: 0.74,
  rules: { minCaptiveEquityPct: 0.26, minConsumptionSharePct: 0.51, captiveExemptFromCss: true, captiveExemptFromAs: true },
  consumptionByCaptiveUsersPct: 1, years: 25, tariffEscalationPct: 0, discomEscalationPct: 0,
  developerCapex: 3.5 * CRORE, developerOmPerYear: 5 * LAKH, degradationPct: 0.005, financing: { ...DEFAULT_FINANCING },
};

export interface CaptiveResult {
  issues: Issue[]; eligible: boolean | null; eligibilityNotes: string[];
  landedCostPerKwh: number; savingPerKwh: number; consumedKwhYear1: number;
  yearly: { year: number; suppliedKwh: number; landedCost: number; discomCost: number; consumerSaving: number; developerRevenue: number }[];
  lifetimeConsumerSaving: number; consumerEquityAmount: number; developer: CashflowResult;
}

export function captiveModel(c: CaptiveInput): CaptiveResult {
  const issues: Issue[] = []; const notes: string[] = [];
  let eligible: boolean | null = null;
  if (c.mode === 'captive' || c.mode === 'group_captive') {
    const eqOk = c.consumerEquityPct >= c.rules.minCaptiveEquityPct, useOk = c.consumptionByCaptiveUsersPct >= c.rules.minConsumptionSharePct;
    eligible = eqOk && useOk;
    notes.push(`Consumer equity ${(c.consumerEquityPct * 100).toFixed(0)}% ${eqOk ? 'meets' : 'is below'} the configured ${(c.rules.minCaptiveEquityPct * 100).toFixed(0)}% minimum`);
    notes.push(`Captive users consume ${(c.consumptionByCaptiveUsersPct * 100).toFixed(0)}% of output — ${useOk ? 'meets' : 'below'} the configured ${(c.rules.minConsumptionSharePct * 100).toFixed(0)}% annual requirement`);
    notes.push('Equity share alone does not establish captive status; the annual consumption test and your state regulation decide it. Confirm with a regulatory adviser.');
    if (!eligible) issues.push({ field: 'rules', severity: 'warning', message: 'Configured captive conditions are not met — surcharges are applied as for open access' });
  }
  if (Math.abs(c.consumerEquityPct + c.developerEquityPct - 1) > 0.001) issues.push({ field: 'consumerEquityPct', severity: 'error', message: 'Consumer and developer equity must add up to 100%' });
  if (c.suppliedKwh > c.annualConsumptionKwh && c.mode !== 'net_metering') issues.push({ field: 'suppliedKwh', severity: 'warning', message: 'Supply exceeds consumption — the extra energy needs banking, export or sale' });
  const onSite = c.mode === 'behind_the_meter' || c.mode === 'zero_export' || c.mode === 'net_metering';
  const css = onSite || (eligible && c.rules.captiveExemptFromCss) ? 0 : c.crossSubsidySurchargePerKwh;
  const as = onSite || (eligible && c.rules.captiveExemptFromAs) ? 0 : c.additionalSurchargePerKwh;
  const grid = onSite ? 0 : c.transmissionPerKwh + c.wheelingPerKwh;
  const loss = onSite ? 0 : c.lossPct;
  // Per kWh consumed: tariff paid on energy injected, grossed up for losses; banking charge on the energy.
  const landed = (c.ppaTariff + grid) / (1 - loss) + css + as + c.electricityDutyPerKwh + c.ppaTariff * c.bankingChargePct;
  const years = Math.round(c.years);
  const supply = degrade(c.suppliedKwh, c.degradationPct, years);
  const yearly = supply.map((s, i) => {
    const consumed = Math.min(s * (1 - loss), c.annualConsumptionKwh);
    const landedY = landed * Math.pow(1 + c.tariffEscalationPct, i), discomY = c.discomTariff * Math.pow(1 + c.discomEscalationPct, i);
    return { year: i + 1, suppliedKwh: s, landedCost: consumed * landedY, discomCost: consumed * discomY, consumerSaving: consumed * (discomY - landedY), developerRevenue: s * c.ppaTariff * Math.pow(1 + c.tariffEscalationPct, i) };
  });
  const developer = cashflow({ years, capex: c.developerCapex, energySoldKwh: supply, revenue: yearly.map((y) => y.developerRevenue), purchaseCost: Array(years).fill(0),
    opex: escalate(c.developerOmPerYear, 0, years), loan: loanFor(c.developerCapex, c.financing), taxRate: c.financing.taxRate, discountRate: c.financing.discountRate });
  return { issues, eligible, eligibilityNotes: notes, landedCostPerKwh: landed, savingPerKwh: c.discomTariff - landed, consumedKwhYear1: yearly[0]?.discomCost ? yearly[0].discomCost / c.discomTariff : 0,
    yearly, lifetimeConsumerSaving: yearly.reduce((a, y) => a + y.consumerSaving, 0), consumerEquityAmount: c.developerCapex * c.financing.equityPct * c.consumerEquityPct, developer };
}

/** BOOT / RESCO / leasing: the developer is paid a tariff or a lease rent until transfer; then the consumer owns it. */
export interface BootInput {
  model: 'boot' | 'resco' | 'lease';
  capex: number; annualKwh: number; degradationPct: number; years: number; transferYear: number;
  tariff: number; tariffEscalationPct: number;        // BOOT / RESCO: per kWh
  annualLeaseRent: number; leaseEscalationPct: number; // lease: fixed rent
  omPerYear: number; consumerOmAfterTransfer: number; discomTariff: number; discomEscalationPct: number;
  financing: FinancingInput;
}
export const DEFAULT_BOOT: BootInput = { model: 'boot', capex: 3.5 * CRORE, annualKwh: 1_642_500, degradationPct: 0.005, years: 25, transferYear: 15, tariff: 4.5, tariffEscalationPct: 0,
  annualLeaseRent: 55 * LAKH, leaseEscalationPct: 0, omPerYear: 5 * LAKH, consumerOmAfterTransfer: 5 * LAKH, discomTariff: 8, discomEscalationPct: 0, financing: { ...DEFAULT_FINANCING } };

export function bootModel(b: BootInput) {
  const issues: Issue[] = [];
  if (b.transferYear < 1 || b.transferYear > b.years) issues.push({ field: 'transferYear', severity: 'error', message: 'Transfer year must fall within the project life' });
  const years = Math.round(b.years), T = Math.round(b.transferYear);
  const gen = degrade(b.annualKwh, b.degradationPct, years);
  const pay = gen.map((g, i) => (i < T ? (b.model === 'lease' ? b.annualLeaseRent * Math.pow(1 + b.leaseEscalationPct, i) : g * b.tariff * Math.pow(1 + b.tariffEscalationPct, i)) : 0));
  const developer = cashflow({ years: T, capex: b.capex, energySoldKwh: gen.slice(0, T), revenue: pay.slice(0, T), purchaseCost: Array(T).fill(0), opex: escalate(b.omPerYear, 0, T),
    loan: loanFor(b.capex, b.financing), taxRate: b.financing.taxRate, discountRate: b.financing.discountRate });
  const consumer = gen.map((g, i) => {
    const discom = g * b.discomTariff * Math.pow(1 + b.discomEscalationPct, i);
    const cost = i < T ? pay[i] : b.consumerOmAfterTransfer;
    return { year: i + 1, kwh: g, discomCost: discom, cost, saving: discom - cost, owner: i < T ? 'Developer' : 'Consumer' };
  });
  return { issues, developer, consumer, lifetimeConsumerSaving: consumer.reduce((a, y) => a + y.saving, 0) };
}
