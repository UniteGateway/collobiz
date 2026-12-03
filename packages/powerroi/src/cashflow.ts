/**
 * cashflowEngine — the year-by-year statement every calculator ends in, with the returns measured from it.
 *
 * Kept distinct on purpose: gross revenue, gross operating margin (revenue − purchased energy), EBITDA (after O&M and
 * other operating costs), profit after financing, free cash flow to the project and to equity, project IRR, equity IRR,
 * annual ROI and simple payback. Taxes are optional (rate 0 by default) and shown as such.
 */
import { amortise, debtServiceByYear, irr, npv, paybackYears, type LoanInput, type LoanSchedule } from './finance';

export interface CashflowInput {
  years: number;
  capex: number;                         // year-0 investment (incl. land, grid, approvals, taxes on capex)
  energySoldKwh: number[];               // per year, delivered and sold
  revenue: number[];                     // per year
  purchaseCost: number[];                // energy bought (charging, grid top-up), per year
  opex: number[];                        // O&M, insurance, EMS, other operating costs, per year
  replacement?: number[];                // mid-life capex (inverters, battery replacement / augmentation)
  loan?: LoanInput | null;               // consolidated borrowing (equity = capex − principal)
  taxRate?: number;                      // 0..1; applied to profit after interest and straight-line depreciation
  depreciationYears?: number;
  discountRate?: number;                 // for NPV and discounted LCOE
}

export interface CashflowYear {
  year: number; energySoldKwh: number; revenue: number; purchaseCost: number; grossMargin: number; opex: number; ebitda: number;
  replacement: number; interest: number; principal: number; debtService: number; depreciation: number; tax: number;
  profitAfterFinancing: number; cfads: number; dscr: number | null; projectCashflow: number; equityCashflow: number;
  cumulativeProject: number; cumulativeEquity: number;
}

export interface CashflowResult {
  rows: CashflowYear[];
  loan: LoanSchedule | null;
  equity: number;
  debt: number;
  metrics: {
    projectIrr: number | null; equityIrr: number | null; projectNpv: number; equityNpv: number;
    annualRoiYear1: number | null;            // year-1 EBITDA ÷ investment
    simplePaybackYears: number | null;        // investment ÷ year-1 EBITDA (unlevered, undiscounted)
    projectPaybackYears: number | null;       // from cumulative project cash flow
    equityPaybackYears: number | null;        // from cumulative equity cash flow
    minDscr: number | null; avgDscr: number | null;
    lifetimeRevenue: number; lifetimeEbitda: number; lifetimeEquityCashflow: number; lifetimeEnergyKwh: number;
  };
}

const at = (a: number[] | undefined, i: number) => (a && Number.isFinite(a[i]) ? a[i] : 0);

export function cashflow(c: CashflowInput): CashflowResult {
  const years = Math.max(1, Math.round(c.years));
  const loan = c.loan && c.loan.principal > 0 ? amortise(c.loan) : null;
  const debt = loan ? c.loan!.principal : 0;
  const fee = loan?.processingFee ?? 0;
  const equity = Math.max(0, c.capex - debt) + fee;
  const ds = loan ? debtServiceByYear(loan, years) : Array.from({ length: years }, () => ({ interest: 0, principal: 0 }));
  const tax = c.taxRate ?? 0;
  const depYears = Math.max(1, c.depreciationYears ?? years);
  const rows: CashflowYear[] = [];
  let cumP = -c.capex, cumE = -equity;
  for (let i = 0; i < years; i++) {
    const revenue = at(c.revenue, i), purchaseCost = at(c.purchaseCost, i), opex = at(c.opex, i), replacement = at(c.replacement, i);
    const grossMargin = revenue - purchaseCost;
    const ebitda = grossMargin - opex;
    const { interest, principal } = ds[i];
    const depreciation = i < depYears ? c.capex / depYears : 0;
    const taxLevered = Math.max(0, ebitda - interest - depreciation) * tax;
    const taxUnlevered = Math.max(0, ebitda - depreciation) * tax;
    const debtService = interest + principal;
    const cfads = ebitda - taxLevered - replacement;
    const projectCashflow = ebitda - taxUnlevered - replacement;
    const equityCashflow = cfads - debtService;
    cumP += projectCashflow; cumE += equityCashflow;
    rows.push({ year: i + 1, energySoldKwh: at(c.energySoldKwh, i), revenue, purchaseCost, grossMargin, opex, ebitda, replacement, interest, principal, debtService,
      depreciation, tax: taxLevered, profitAfterFinancing: ebitda - interest - depreciation - taxLevered, cfads, dscr: debtService > 0 ? cfads / debtService : null,
      projectCashflow, equityCashflow, cumulativeProject: cumP, cumulativeEquity: cumE });
  }
  const pcf = [-c.capex, ...rows.map((r) => r.projectCashflow)];
  const ecf = [-equity, ...rows.map((r) => r.equityCashflow)];
  const dscrs = rows.map((r) => r.dscr).filter((x): x is number => x != null);
  const rate = c.discountRate ?? 0.1;
  const y1 = rows[0]?.ebitda ?? 0;
  return {
    rows, loan, equity, debt,
    metrics: {
      projectIrr: irr(pcf), equityIrr: equity > 0 ? irr(ecf) : null, projectNpv: npv(rate, pcf), equityNpv: npv(rate, ecf),
      annualRoiYear1: c.capex > 0 ? y1 / c.capex : null,
      simplePaybackYears: y1 > 0 && c.capex > 0 ? c.capex / y1 : null,
      projectPaybackYears: paybackYears(pcf), equityPaybackYears: equity > 0 ? paybackYears(ecf) : null,
      minDscr: dscrs.length ? Math.min(...dscrs) : null, avgDscr: dscrs.length ? dscrs.reduce((a, b) => a + b, 0) / dscrs.length : null,
      lifetimeRevenue: rows.reduce((a, r) => a + r.revenue, 0), lifetimeEbitda: rows.reduce((a, r) => a + r.ebitda, 0),
      lifetimeEquityCashflow: ecf.reduce((a, b) => a + b, 0), lifetimeEnergyKwh: rows.reduce((a, r) => a + r.energySoldKwh, 0),
    },
  };
}

/** Financing block shared by every calculator's inputs. */
export interface FinancingInput {
  equityPct: number;            // 0..1 (0.2 default); 1 = all equity
  interestRate: number;         // 0.09
  tenureYears: number;          // 10
  moratoriumMonths?: number;
  frequency?: 'monthly' | 'quarterly' | 'annual';
  processingFeePct?: number;
  constructionMonths?: number;
  balloonPct?: number;
  discountRate?: number;        // 0.10 default
  taxRate?: number;             // 0 default (taxes excluded unless set)
}
export const DEFAULT_FINANCING: FinancingInput = { equityPct: 0.2, interestRate: 0.09, tenureYears: 10, moratoriumMonths: 0, frequency: 'monthly', processingFeePct: 0, discountRate: 0.1, taxRate: 0 };

export function loanFor(capex: number, f: FinancingInput): LoanInput | null {
  const principal = capex * (1 - Math.min(1, Math.max(0, f.equityPct)));
  if (principal <= 0) return null;
  return { principal, annualRate: f.interestRate, tenureYears: f.tenureYears, moratoriumMonths: f.moratoriumMonths, frequency: f.frequency, processingFeePct: f.processingFeePct, constructionMonths: f.constructionMonths, balloonPct: f.balloonPct };
}

/** Escalated series: base × (1 + esc)^(t−1) for t = 1..years. */
export const escalate = (base: number, esc: number, years: number) => Array.from({ length: years }, (_, i) => base * Math.pow(1 + esc, i));
