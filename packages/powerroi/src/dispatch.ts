/**
 * dispatchEngine — time-block arbitrage for a battery on exchange (IEX DAM/RTM/GDAM) or any user-entered prices.
 *
 * Prices are what the user enters or imports (CSV); nothing is fetched or invented. The optimiser pairs a charging
 * block with a later discharging block, best spread first, in small energy steps, and only keeps a pair if the
 * battery's state of charge stays within its usable range and neither block exceeds the PCS limit. A pair is worth
 * doing only if: sale price × η_discharge − buy price ÷ η_charge − degradation cost > 0 (per kWh of energy stored).
 */
import type { Issue } from './units';

export interface DispatchInput {
  prices: number[];                // ₹/kWh per block (24 hourly or 96 × 15-minute), user-entered
  blockHours: number;              // 1 or 0.25
  usableKwh: number; pcsKw: number;
  chargeEff: number; dischargeEff: number;
  maxCyclesPerDay: number;
  buyAdderPerKwh: number;          // exchange fee, transmission, OA on purchases
  sellDeductionPerKwh: number;     // fees on sales
  degradationCostPerKwh: number;   // battery wear per kWh discharged
  startSocKwh?: number;            // usable energy at block 0 (default 0)
  chargeAllowed?: boolean[];       // optional windows
  dischargeAllowed?: boolean[];
}

export interface DispatchBlock { block: number; price: number; chargeKwh: number; dischargeKwh: number; socKwh: number; action: 'charge' | 'discharge' | 'idle' }
export interface DispatchResult {
  issues: Issue[]; blocks: DispatchBlock[];
  energyBoughtKwh: number; energySoldKwh: number; cycles: number;
  purchaseCost: number; saleRevenue: number; degradationCost: number; dailyMargin: number; monthlyMargin: number; annualMargin: number;
  avgBuyPrice: number; avgSellPrice: number;
  breakEvenSellPrice: number;      // average sell price needed to cover average buy cost, losses and wear
  minimumSpread: number;           // at the average buy price
}

export function validatePrices(prices: number[], blockHours: number): Issue[] {
  const out: Issue[] = [];
  const expect = Math.round(24 / blockHours);
  if (prices.length !== expect) out.push({ field: 'prices', severity: 'error', message: `Expected ${expect} blocks for ${blockHours === 1 ? 'hourly' : '15-minute'} prices, got ${prices.length}` });
  if (prices.some((p) => !Number.isFinite(p) || p < 0)) out.push({ field: 'prices', severity: 'error', message: 'Prices must be numbers of zero or more' });
  return out;
}

/** Parses "block,price" or one price per line (CSV from the user's own exchange data). ₹/MWh values are converted. */
export function parsePriceCsv(text: string): { prices: number[]; unit: 'kwh' | 'mwh' } {
  const vals = text.split(/\r?\n/).map((l) => l.trim()).filter(Boolean).filter((l) => /\d/.test(l))
    .map((l) => { const parts = l.split(/[,;\t]/).map((p) => p.trim()); return Number(parts[parts.length - 1].replace(/[^\d.-]/g, '')); }).filter((n) => Number.isFinite(n));
  const mwh = vals.length > 0 && vals.reduce((a, b) => a + b, 0) / vals.length > 100; // exchanges publish ₹/MWh
  return { prices: mwh ? vals.map((v) => v / 1000) : vals, unit: mwh ? 'mwh' : 'kwh' };
}

export function dispatch(d: DispatchInput): DispatchResult {
  const issues = validatePrices(d.prices, d.blockHours);
  const n = d.prices.length;
  const charge = Array(n).fill(0), discharge = Array(n).fill(0);
  const stored = Array(n).fill(0);                 // energy in storage at the END of each block, from paired trades
  const start = Math.min(d.startSocKwh ?? 0, d.usableKwh);
  const blockKwh = d.pcsKw * d.blockHours;
  const step = Math.max(blockKwh / 20, 1e-3);
  const buy = (i: number) => d.prices[i] + d.buyAdderPerKwh;
  const sell = (j: number) => d.prices[j] - d.sellDeductionPerKwh;
  // Gain per kWh stored: sold energy = stored × η_d, bought energy = stored ÷ η_c.
  const gain = (i: number, j: number) => sell(j) * d.dischargeEff - buy(i) / d.chargeEff - d.degradationCostPerKwh * d.dischargeEff;
  const pairs: { i: number; j: number; g: number }[] = [];
  for (let i = 0; i < n; i++) if (d.chargeAllowed?.[i] !== false) for (let j = i + 1; j < n; j++) if (d.dischargeAllowed?.[j] !== false) { const g = gain(i, j); if (g > 0) pairs.push({ i, j, g }); }
  pairs.sort((a, b) => b.g - a.g);
  const maxStoredThroughput = d.usableKwh * d.maxCyclesPerDay;
  let throughput = 0;
  if (!issues.some((x) => x.severity === 'error') && d.usableKwh > 0 && d.pcsKw > 0 && d.chargeEff > 0 && d.dischargeEff > 0) {
    for (const p of pairs) {
      while (throughput < maxStoredThroughput - 1e-9) {
        const q = Math.min(step, maxStoredThroughput - throughput);
        // PCS limits on grid-side energy in each block.
        if (charge[p.i] + q / d.chargeEff > blockKwh + 1e-9 || discharge[p.j] + q * d.dischargeEff > blockKwh + 1e-9) break;
        if (discharge[p.i] > 0 || charge[p.j] > 0) break;   // no simultaneous charge and discharge in a block
        let ok = true;
        for (let k = p.i; k < p.j; k++) if (start + stored[k] + q > d.usableKwh + 1e-9) { ok = false; break; }
        if (!ok) break;
        for (let k = p.i; k < p.j; k++) stored[k] += q;
        charge[p.i] += q / d.chargeEff; discharge[p.j] += q * d.dischargeEff; throughput += q;
      }
    }
  }
  const blocks: DispatchBlock[] = d.prices.map((price, k) => ({ block: k, price, chargeKwh: charge[k], dischargeKwh: discharge[k], socKwh: start + stored[k],
    action: charge[k] > 1e-9 ? 'charge' : discharge[k] > 1e-9 ? 'discharge' : 'idle' }));
  const bought = charge.reduce((a, b) => a + b, 0), sold = discharge.reduce((a, b) => a + b, 0);
  const purchaseCost = charge.reduce((a, c, i) => a + c * buy(i), 0), saleRevenue = discharge.reduce((a, c, j) => a + c * sell(j), 0);
  const degradationCost = sold * d.degradationCostPerKwh;
  const margin = saleRevenue - purchaseCost - degradationCost;
  const avgBuy = bought > 0 ? purchaseCost / bought : Math.min(...d.prices.map((_, i) => buy(i)));
  const rt = d.chargeEff * d.dischargeEff;
  const breakEven = avgBuy / rt + d.degradationCostPerKwh;
  if (!pairs.length) issues.push({ field: 'prices', severity: 'warning', message: 'No profitable charge-then-discharge pair at these prices after losses, fees and battery wear' });
  return { issues, blocks, energyBoughtKwh: bought, energySoldKwh: sold, cycles: d.usableKwh > 0 ? throughput / d.usableKwh : 0, purchaseCost, saleRevenue, degradationCost,
    dailyMargin: margin, monthlyMargin: margin * 30, annualMargin: margin * 365, avgBuyPrice: avgBuy, avgSellPrice: sold > 0 ? saleRevenue / sold : 0,
    breakEvenSellPrice: breakEven + d.sellDeductionPerKwh, minimumSpread: breakEven + d.sellDeductionPerKwh - avgBuy };
}
