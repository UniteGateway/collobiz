/**
 * financingEngine, irrEngine, npvEngine — loans, amortisation, IRR, NPV and payback. All amounts in one currency unit
 * (rupees by default); rates as decimals (0.09 = 9%).
 */

export interface LoanInput {
  principal: number;
  annualRate: number;          // 0.09
  tenureYears: number;         // repayment period after any moratorium
  moratoriumMonths?: number;   // interest-only months before repayments start
  frequency?: 'monthly' | 'quarterly' | 'annual';
  processingFeePct?: number;   // one-off, on principal
  balloonPct?: number;         // share of principal repaid in one sum with the last instalment
  /** Interest during construction is capitalised into the principal (simple interest over these months). */
  constructionMonths?: number;
  prepayments?: { month: number; amount: number }[];
}

export interface LoanPeriod { period: number; month: number; year: number; opening: number; interest: number; principal: number; payment: number; closing: number }
export interface LoanSchedule {
  periods: LoanPeriod[];
  instalment: number;           // regular instalment after the moratorium (EMI for monthly)
  capitalisedIdc: number;
  processingFee: number;
  totalInterest: number;
  totalPaid: number;
  byYear: { year: number; interest: number; principal: number; payment: number; closing: number }[];
}

const PER_YEAR = { monthly: 12, quarterly: 4, annual: 1 } as const;

/** Level instalment. r is the periodic rate; zero interest is principal / n (no division by zero). */
export function instalment(principal: number, periodicRate: number, n: number): number {
  if (n <= 0 || principal <= 0) return 0;
  if (periodicRate === 0) return principal / n;
  return (principal * periodicRate) / (1 - Math.pow(1 + periodicRate, -n));
}

/** Monthly EMI = loan × r / [1 − (1 + r)^−n], r = annual rate / 12, n = months. */
export const emi = (principal: number, annualRate: number, years: number) => instalment(principal, annualRate / 12, Math.round(years * 12));

export function amortise(l: LoanInput): LoanSchedule {
  const freq = l.frequency ?? 'monthly';
  const k = PER_YEAR[freq];
  const r = l.annualRate / k;
  const monthsPer = 12 / k;
  const idc = l.constructionMonths ? l.principal * l.annualRate * (l.constructionMonths / 12) : 0;
  let bal = l.principal + idc;
  const balloon = bal * (l.balloonPct ?? 0);
  const morPeriods = Math.round((l.moratoriumMonths ?? 0) / monthsPer);
  const n = Math.max(0, Math.round(l.tenureYears * k));
  // Level instalment on the amortising part; the balloon accrues interest and is paid at the end.
  const amortising = bal - balloon;
  const inst = instalment(amortising, r, n) + balloon * r;
  const periods: LoanPeriod[] = [];
  const pre = new Map<number, number>();
  for (const p of l.prepayments ?? []) pre.set(p.month, (pre.get(p.month) ?? 0) + p.amount);
  const total = morPeriods + n;
  for (let i = 1; i <= total && bal > 1e-6; i++) {
    const month = i * monthsPer;
    const interest = bal * r;
    let principal = 0;
    if (i > morPeriods) {
      principal = Math.min(bal, inst - interest);
      if (i === total) principal = bal; // last instalment clears the balance (incl. balloon)
    }
    let extra = 0;
    for (let m = month - monthsPer + 1; m <= month; m++) extra += pre.get(m) ?? 0;
    principal = Math.min(bal, principal + extra);
    const payment = interest + principal;
    periods.push({ period: i, month, year: Math.ceil(month / 12), opening: bal, interest, principal, payment, closing: bal - principal });
    bal -= principal;
  }
  const byYear = new Map<number, { year: number; interest: number; principal: number; payment: number; closing: number }>();
  for (const p of periods) {
    const y = byYear.get(p.year) ?? { year: p.year, interest: 0, principal: 0, payment: 0, closing: 0 };
    y.interest += p.interest; y.principal += p.principal; y.payment += p.payment; y.closing = p.closing;
    byYear.set(p.year, y);
  }
  const totalInterest = periods.reduce((a, p) => a + p.interest, 0);
  const processingFee = l.principal * (l.processingFeePct ?? 0);
  return { periods, instalment: n ? inst : 0, capitalisedIdc: idc, processingFee, totalInterest, totalPaid: totalInterest + periods.reduce((a, p) => a + p.principal, 0) + processingFee, byYear: [...byYear.values()] };
}

/** Annual debt service by project year (1-based), length `years`. */
export function debtServiceByYear(s: LoanSchedule, years: number) {
  const out = Array.from({ length: years }, () => ({ interest: 0, principal: 0 }));
  for (const y of s.byYear) if (y.year >= 1 && y.year <= years) { out[y.year - 1].interest += y.interest; out[y.year - 1].principal += y.principal; }
  return out;
}

/** NPV of cash flows where cf[0] is at time 0 (today) and cf[t] at the end of year t. */
export function npv(rate: number, cf: number[]): number {
  return cf.reduce((acc, c, t) => acc + c / Math.pow(1 + rate, t), 0);
}

/**
 * IRR by bracketed bisection (robust for the conventional "invest then earn" profile). Returns null when the cash
 * flows never change sign or no rate between −99% and 1000% makes NPV zero — never a made-up number.
 */
export function irr(cf: number[]): number | null {
  if (!cf.some((c) => c < 0) || !cf.some((c) => c > 0)) return null;
  let lo = -0.99, hi = 10;
  let flo = npv(lo, cf), fhi = npv(hi, cf);
  if (Number.isNaN(flo) || Number.isNaN(fhi) || flo * fhi > 0) return null;
  for (let i = 0; i < 200; i++) {
    const mid = (lo + hi) / 2;
    const f = npv(mid, cf);
    if (Math.abs(f) < 1e-7 || hi - lo < 1e-10) return mid;
    if (f * flo < 0) { hi = mid; fhi = f; } else { lo = mid; flo = f; }
  }
  return (lo + hi) / 2;
}

/** Years until cumulative cash flow turns non-negative, interpolated within the year; null if never. */
export function paybackYears(cf: number[]): number | null {
  let cum = cf[0] ?? 0;
  if (cum >= 0) return 0;
  for (let t = 1; t < cf.length; t++) {
    const prev = cum; cum += cf[t];
    if (cum >= 0) return t - 1 + (cf[t] === 0 ? 0 : -prev / cf[t]);
  }
  return null;
}

/** Tenure comparison (5, 7, 10, 12, 15, 20 years by default). */
export function compareTenures(principal: number, annualRate: number, tenures = [5, 7, 10, 12, 15, 20]) {
  return tenures.map((t) => {
    const s = amortise({ principal, annualRate, tenureYears: t });
    return { tenureYears: t, emi: s.instalment, annualDebtService: s.instalment * 12, totalInterest: s.totalInterest };
  });
}
