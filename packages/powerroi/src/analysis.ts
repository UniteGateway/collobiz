/**
 * sensitivityEngine and comparisonEngine.
 * Sensitivity re-runs a model with one input changed at a time (tornado) or a grid of two inputs (heatmap), and three
 * named scenarios. Comparison normalises projects by investment, export MW and delivered energy and highlights the best
 * project for each metric — never declaring one project universally superior.
 */

export interface Lever<T> { key: string; label: string; apply: (input: T, factor: number) => T }

/** Deep clone that keeps numbers/arrays/objects (inputs are plain data). */
export const clone = <T>(v: T): T => JSON.parse(JSON.stringify(v));

export function tornado<T>(base: T, run: (i: T) => number | null, levers: Lever<T>[], swing = 0.1) {
  const baseValue = run(base);
  return levers.map((l) => {
    const low = run(l.apply(clone(base), 1 - swing)), high = run(l.apply(clone(base), 1 + swing));
    return { key: l.key, label: l.label, low, high, base: baseValue, range: Math.abs((high ?? 0) - (low ?? 0)) };
  }).sort((a, b) => b.range - a.range);
}

export function heatmap<T>(base: T, run: (i: T) => number | null, x: Lever<T>, y: Lever<T>, factors = [0.8, 0.9, 1, 1.1, 1.2]) {
  return { x: x.label, y: y.label, factors, cells: factors.map((fy) => factors.map((fx) => run(x.apply(y.apply(clone(base), fy), fx)))) };
}

/** Value of a metric across a range of one input (break-even and cumulative-cash charts). */
export function sweep<T>(base: T, run: (i: T) => number | null, lever: Lever<T>, factors: number[]) {
  return factors.map((f) => ({ factor: f, value: run(lever.apply(clone(base), f)) }));
}

export interface ScenarioSet<T> { conservative: T; base: T; optimistic: T }
/** Builds conservative and optimistic cases by moving each lever against or with the project by `swing`. */
export function scenarios<T>(base: T, levers: { lever: Lever<T>; better: 'higher' | 'lower' }[], swing = 0.1): ScenarioSet<T> {
  let c = clone(base), o = clone(base);
  for (const { lever, better } of levers) {
    c = lever.apply(c, better === 'higher' ? 1 - swing : 1 + swing);
    o = lever.apply(o, better === 'higher' ? 1 + swing : 1 - swing);
  }
  return { conservative: c, base: clone(base), optimistic: o };
}

export interface CompareMetric { key: string; label: string; better: 'higher' | 'lower'; unit?: string }
export interface CompareProject { id: string; name: string; type: string; values: Record<string, number | null> }

export const COMPARE_METRICS: CompareMetric[] = [
  { key: 'investment', label: 'Total investment', better: 'lower', unit: 'money' },
  { key: 'exportMw', label: 'AC export capacity (MW)', better: 'higher' },
  { key: 'annualDeliveredKwh', label: 'Annual delivered energy', better: 'higher', unit: 'kwh' },
  { key: 'cuf', label: 'CUF (delivered)', better: 'higher', unit: 'pct' },
  { key: 'generationCost', label: 'Generation / supply cost per kWh', better: 'lower', unit: 'tariff' },
  { key: 'chargingCost', label: 'Charging cost per kWh', better: 'lower', unit: 'tariff' },
  { key: 'sellingPrice', label: 'Selling price per kWh', better: 'higher', unit: 'tariff' },
  { key: 'grossRevenue', label: 'Gross revenue (year 1)', better: 'higher', unit: 'money' },
  { key: 'ebitda', label: 'Operating profit (EBITDA, year 1)', better: 'higher', unit: 'money' },
  { key: 'projectIrr', label: 'Project IRR', better: 'higher', unit: 'pct' },
  { key: 'equityIrr', label: 'Equity IRR', better: 'higher', unit: 'pct' },
  { key: 'npv', label: 'NPV', better: 'higher', unit: 'money' },
  { key: 'minDscr', label: 'Minimum DSCR', better: 'higher' },
  { key: 'monthlyEmi', label: 'Monthly EMI', better: 'lower', unit: 'money' },
  { key: 'netCashflow', label: 'Net cash flow to equity (year 1)', better: 'higher', unit: 'money' },
  { key: 'paybackYears', label: 'Payback (years)', better: 'lower' },
  { key: 'lifetimeReturns', label: 'Lifetime cash to equity', better: 'higher', unit: 'money' },
  { key: 'batteryReplacement', label: 'Battery replacement spend', better: 'lower', unit: 'money' },
  { key: 'ebitdaPerCrore', label: 'EBITDA per ₹1 crore invested', better: 'higher', unit: 'money' },
  { key: 'investmentPerMw', label: 'Investment per export MW', better: 'lower', unit: 'money' },
  { key: 'investmentPerMwh', label: 'Investment per MWh delivered a year', better: 'lower', unit: 'money' },
];

export function compare(projects: CompareProject[], metrics = COMPARE_METRICS) {
  // Normalised metrics are derived here so every project is treated the same way.
  const withNorm = projects.map((p) => {
    const v = { ...p.values };
    const inv = v.investment ?? null, mw = v.exportMw ?? null, kwhY = v.annualDeliveredKwh ?? null;
    v.ebitdaPerCrore = inv && v.ebitda != null ? (v.ebitda / inv) * 1e7 : null;
    v.investmentPerMw = inv && mw ? inv / mw : null;
    v.investmentPerMwh = inv && kwhY ? inv / (kwhY / 1000) : null;
    return { ...p, values: v };
  });
  const best: Record<string, string[]> = {};
  for (const m of metrics) {
    const vals = withNorm.map((p) => ({ id: p.id, v: p.values[m.key] })).filter((x): x is { id: string; v: number } => x.v != null && Number.isFinite(x.v));
    if (vals.length < 2) continue;
    const target = m.better === 'higher' ? Math.max(...vals.map((x) => x.v)) : Math.min(...vals.map((x) => x.v));
    best[m.key] = vals.filter((x) => x.v === target).map((x) => x.id);
  }
  return { metrics, projects: withNorm, best, note: 'Highlights the best project for each metric. No single project is ranked best overall — weigh the metrics that matter for your decision.' };
}
