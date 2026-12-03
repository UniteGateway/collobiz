/** Units, formatting and the validation issue shape shared by every engine. */
export const LAKH = 1e5;
export const CRORE = 1e7;

export interface Issue { field: string; message: string; severity: 'error' | 'warning' }
export const hasErrors = (issues: Issue[]) => issues.some((i) => i.severity === 'error');

/** ₹ in lakh/crore (Indian) or plain grouping for other currencies. */
export function money(v: number | null | undefined, currency = 'INR', digits = 2): string {
  if (v == null || !Number.isFinite(v)) return '—';
  const neg = v < 0; const a = Math.abs(v);
  let s: string;
  if (currency === 'INR') {
    s = a >= CRORE ? `₹${(a / CRORE).toFixed(digits)} Cr` : a >= LAKH ? `₹${(a / LAKH).toFixed(digits)} L` : `₹${Math.round(a).toLocaleString('en-IN')}`;
  } else {
    const sym: Record<string, string> = { USD: '$', EUR: '€', GBP: '£', AED: 'AED ' };
    s = `${sym[currency] ?? `${currency} `}${a >= 1e6 ? `${(a / 1e6).toFixed(digits)} m` : Math.round(a).toLocaleString('en-US')}`;
  }
  return neg ? `−${s}` : s;
}
export const pct = (v: number | null | undefined, digits = 2) => (v == null || !Number.isFinite(v) ? '—' : `${(v * 100).toFixed(digits)}%`);
export const kwh = (v: number) => (Math.abs(v) >= 1e6 ? `${(v / 1e6).toFixed(2)} GWh` : Math.abs(v) >= 1e3 ? `${(v / 1e3).toFixed(1)} MWh` : `${Math.round(v)} kWh`);
