/**
 * Unite Product Factory — Phase 1. Combines a catalogue of base products with renewable-energy options and markets,
 * looks for real demand evidence (approved opportunity-feed items and open demand pools) and ranks the combinations.
 *
 * Rules: the score is a demand-signal ranking, not a sales forecast. Evidence is only what was found, with its link.
 * Sizing is an estimate from loads and sun hours entered by Unite (with their source); nothing is filled in by guesswork.
 */
import { z } from 'zod';

export const PF_ENERGY = {
  solar: { label: 'Rooftop / ground solar (grid-tied)', short: 'solar', offGrid: false, battery: false },
  solar_battery: { label: 'Solar with battery (off-grid)', short: 'solar + battery', offGrid: true, battery: true },
  solar_hybrid: { label: 'Solar hybrid (grid + battery backup)', short: 'hybrid solar', offGrid: false, battery: true },
  wind_solar: { label: 'Wind–solar hybrid', short: 'wind–solar', offGrid: false, battery: false },
  efficiency: { label: 'Unite Powertek energy-saving controls', short: 'Powertek controls', offGrid: false, battery: false },
} as const;
export type PfEnergy = keyof typeof PF_ENERGY;
export const PF_ENERGY_KEYS = Object.keys(PF_ENERGY) as [PfEnergy, ...PfEnergy[]];

export const PF_STATUS = { new: 'New', shortlisted: 'Shortlisted', published: 'Published to members', rejected: 'Rejected' } as const;
export type PfStatus = keyof typeof PF_STATUS;

export const PF_INTEREST_ROLES = {
  manufacturer: 'Manufacturer', distributor: 'Distributor', dealer: 'Dealer', installer: 'Installer / EPC', investor: 'Investor', sales_agent: 'Sales agent', buyer: 'Buyer',
} as const;
export type PfInterestRole = keyof typeof PF_INTEREST_ROLES;

const kw = z.array(z.string().trim().min(2).max(40)).max(30);
const optNum = (min: number, max: number) => z.number().min(min).max(max).nullable().optional();
const optText = (max: number) => z.string().trim().max(max).nullable().optional();

export const PfProductSchema = z.object({
  name: z.string().trim().min(2).max(80),
  category: z.string().trim().min(2).max(60),
  description: z.string().trim().min(5).max(800),
  keywords: kw.min(1),
  energyFit: z.array(z.enum(PF_ENERGY_KEYS)).min(1).max(5),
  /** Typical electrical load and daily running hours, entered by Unite from a datasheet. Both or neither. */
  loadKw: optNum(0.01, 100000), hoursPerDay: optNum(0.1, 24), loadSource: optText(200),
  active: z.boolean().default(true),
});
export type PfProductInput = z.infer<typeof PfProductSchema>;

export const PfMarketSchema = z.object({
  code: z.string().trim().regex(/^[a-z0-9_-]{2,30}$/, 'Use lower-case letters, digits, - or _'),
  name: z.string().trim().min(2).max(80),
  country: z.string().trim().length(2).transform((s) => s.toUpperCase()),
  region: z.string().trim().max(60).nullable().optional(),
  /** Words that tie a feed item or demand pool to this market (place names, issues such as "water scarcity"). */
  keywords: kw.min(1),
  /** Peak sun hours a day, with its source (e.g. a national solar resource atlas). Needed for sizing. */
  peakSunHours: optNum(1, 9), sunSource: optText(200),
  active: z.boolean().default(true),
});
export type PfMarketInput = z.infer<typeof PfMarketSchema>;

export const PfSettingsSchema = z.object({
  autoScan: z.boolean().default(true),
  runAtIst: z.string().regex(/^\d{2}:\d{2}$/).default('07:00'),
  /** After each scan, ask the AI model to draft concepts for this many of the top new ideas (0 = off). */
  autoDraftTop: z.number().int().min(0).max(20).default(3),
  /** Keep only combinations with at least this many evidence items (0 keeps every combination as a "no evidence yet" idea). */
  minEvidence: z.number().int().min(0).max(20).default(1),
});
export type PfSettings = z.infer<typeof PfSettingsSchema>;
export const DEFAULT_PF_SETTINGS: PfSettings = { autoScan: true, runAtIst: '07:00', autoDraftTop: 3, minEvidence: 1 };

export const PfInterestSchema = z.object({ role: z.enum(Object.keys(PF_INTEREST_ROLES) as [PfInterestRole, ...PfInterestRole[]]), note: z.string().trim().max(600).optional() });
export const PfStatusSchema = z.object({ status: z.enum(Object.keys(PF_STATUS) as [PfStatus, ...PfStatus[]]), note: z.string().trim().max(400).optional() });

// ------------------------------------------------------------------ matching

export interface PfSignal { kind: 'feed' | 'pool'; ref: string; title: string; text: string; url: string | null; source: string; date: string | null; country: string | null; quantity?: number | null }
export interface PfEvidence { kind: 'feed' | 'pool'; ref: string; title: string; url: string | null; source: string; date: string | null; matched: string[]; marketMatch: boolean }

const norm = (s: string) => ` ${s.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()} `;
/** Whole-word (or whole-phrase) keyword hits in a text. */
export function pfHits(text: string, keywords: string[]): string[] {
  const t = norm(text);
  return [...new Set(keywords.map((k) => k.toLowerCase().trim()).filter((k) => k && t.includes(norm(k))))];
}

/**
 * Evidence for one product in one market: a signal must mention the product. It counts for the market if it names the
 * market; a signal that names no catalogue market at all counts for every market in its country. `namesAnyMarket` says,
 * per signal ref, whether it names some market (so a Telangana notice is not counted for Gujarat).
 */
export function pfEvidence(product: { keywords: string[] }, market: { keywords: string[]; country: string }, signals: PfSignal[], namesAnyMarket?: Map<string, boolean>): PfEvidence[] {
  const out: PfEvidence[] = [];
  for (const s of signals) {
    const matched = pfHits(`${s.title} ${s.text}`, product.keywords);
    if (!matched.length) continue;
    const named = pfHits(`${s.title} ${s.text}`, market.keywords).length > 0;
    const marketMatch = named || (!(namesAnyMarket?.get(s.ref) ?? false) && s.country != null && s.country.toUpperCase() === market.country.toUpperCase());
    if (!marketMatch) continue;
    out.push({ kind: s.kind, ref: s.ref, title: s.title, url: s.url, source: s.source, date: s.date, matched, marketMatch });
  }
  return out;
}

// ------------------------------------------------------------------ scoring

export interface PfScore { score: number; label: string; parts: { demand: number; recency: number; pooled: number; fit: number }; notes: string[] }
const daysAgo = (d: string | null, now: Date) => (d ? (now.getTime() - new Date(d).getTime()) / 86_400_000 : Infinity);

/**
 * Demand-signal score 0–100: number of matching items (up to 50), how recent they are (up to 20), demand pooled by
 * members (up to 15) and how well the energy option fits the product's use (up to 15). Without evidence the score is
 * at most 15 and says so.
 */
export function pfScore(input: { evidence: PfEvidence[]; energy: PfEnergy; offGridNeed: boolean; hasSizing: boolean; now?: Date }): PfScore {
  const now = input.now ?? new Date();
  const n = input.evidence.length;
  const demand = Math.min(50, n * 10);
  const recent = input.evidence.filter((e) => daysAgo(e.date, now) <= 30).length;
  const recency = n ? Math.round(20 * (recent / n)) : 0;
  const pooled = Math.min(15, input.evidence.filter((e) => e.kind === 'pool').length * 8);
  const e = PF_ENERGY[input.energy];
  const fit = Math.min(15, (input.offGridNeed && e.offGrid ? 10 : input.offGridNeed ? 4 : 7) + (input.hasSizing ? 5 : 0));
  const score = demand + recency + pooled + fit;
  const notes: string[] = [];
  if (!n) notes.push('No demand evidence found yet — this is a catalogue combination only.');
  if (!input.hasSizing) notes.push('Sizing needs the product load and the market sun hours.');
  if (n && !recent) notes.push('No evidence from the last 30 days.');
  return { score, label: !n ? 'No evidence yet' : score >= 70 ? 'Strong signal' : score >= 45 ? 'Moderate signal' : 'Weak signal', parts: { demand, recency, pooled, fit }, notes };
}

// ------------------------------------------------------------------ sizing (estimate)

export interface PfSizing { dailyKwh: number; pvKwp: number; batteryKwh: number | null; assumptions: string[] }
/** Solar size for one unit of the product. Returns null when the load, hours or sun hours are missing, or for controls only. */
export function pfSizing(p: { loadKw?: number | null; hoursPerDay?: number | null }, m: { peakSunHours?: number | null }, energy: PfEnergy): PfSizing | null {
  if (energy === 'efficiency' || !p.loadKw || !p.hoursPerDay || !m.peakSunHours) return null;
  const PR = 0.75, DOD = 0.8;
  const dailyKwh = p.loadKw * p.hoursPerDay;
  const share = energy === 'wind_solar' ? 0.6 : 1; // the solar part of a hybrid; wind needs a site study
  const pvKwp = (dailyKwh * share) / (m.peakSunHours * PR);
  const e = PF_ENERGY[energy];
  const batteryKwh = e.battery ? (dailyKwh * (e.offGrid ? 0.6 : 0.3)) / DOD : null;
  const r = (x: number) => Math.round(x * 100) / 100;
  return {
    dailyKwh: r(dailyKwh), pvKwp: r(pvKwp), batteryKwh: batteryKwh == null ? null : r(batteryKwh),
    assumptions: [
      `Load ${p.loadKw} kW × ${p.hoursPerDay} h a day`, `${m.peakSunHours} peak sun hours`, `Performance ratio ${PR}`,
      ...(energy === 'wind_solar' ? ['Solar covers 60% of energy; wind share needs a site wind study'] : []),
      ...(batteryKwh != null ? [`Battery covers ${e.offGrid ? 60 : 30}% of daily energy at ${DOD * 100}% depth of discharge`] : []),
      'Estimate only — confirm with the manufacturer datasheet and a site survey.',
    ],
  };
}

// ------------------------------------------------------------------ combinations

export interface PfCandidate { productId: string; energy: PfEnergy; marketCode: string; title: string; pitch: string; evidence: PfEvidence[]; score: PfScore; sizing: PfSizing | null }
export interface PfCatalogueProduct { id: string; name: string; category: string; keywords: string[]; energyFit: PfEnergy[]; loadKw: number | null; hoursPerDay: number | null; active: boolean }
export interface PfCatalogueMarket { code: string; name: string; country: string; keywords: string[]; peakSunHours: number | null; active: boolean }

/** Every active product × its fitting energy options × active market, with evidence, score and sizing. */
export function pfCombine(products: PfCatalogueProduct[], markets: PfCatalogueMarket[], signals: PfSignal[], now = new Date()): PfCandidate[] {
  const out: PfCandidate[] = [];
  const active = markets.filter((x) => x.active);
  const namesAnyMarket = new Map(signals.map((s) => [s.ref, active.some((m) => pfHits(`${s.title} ${s.text}`, m.keywords).length > 0)]));
  for (const p of products.filter((x) => x.active)) {
    for (const m of active) {
      const evidence = pfEvidence(p, m, signals, namesAnyMarket);
      for (const energy of p.energyFit) {
        const e = PF_ENERGY[energy];
        const sizing = pfSizing(p, m, energy);
        const offGridNeed = pfHits(evidence.map((x) => x.title).join(' '), ['off grid', 'off-grid', 'remote', 'rural', 'village', 'island', 'no electricity', 'unelectrified']).length > 0;
        const score = pfScore({ evidence, energy, offGridNeed, hasSizing: !!sizing, now });
        out.push({
          productId: p.id, energy, marketCode: m.code, evidence, score, sizing,
          title: energy === 'efficiency' ? `${p.name} with ${e.short} — ${m.name}` : `${cap(e.short)}-powered ${p.name.toLowerCase()} — ${m.name}`,
          pitch: `${p.name} packaged with ${e.label.toLowerCase()} for buyers in ${m.name}${energy === 'efficiency' ? ', cutting the energy it draws' : ', so it runs on its own clean power'}.`,
        });
      }
    }
  }
  return out.sort((a, b) => b.score.score - a.score.score);
}
const cap = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);

// ------------------------------------------------------------------ starter catalogue (names and keywords only — loads and sun hours are left for Unite to enter with a source)

export const PF_STARTER_PRODUCTS: Omit<PfProductInput, 'active'>[] = [
  { name: 'Conveyor system', category: 'Material handling', description: 'Belt and roller conveyors for factories, warehouses, mines and ports.', keywords: ['conveyor', 'conveyors', 'material handling', 'belt conveyor'], energyFit: ['solar', 'solar_hybrid', 'efficiency'] },
  { name: 'Atmospheric water generator', category: 'Water', description: 'Makes drinking water from air humidity — the "Water Bank" idea for dry, humid regions.', keywords: ['atmospheric water', 'water generator', 'water from air', 'drinking water', 'water scarcity', 'potable water'], energyFit: ['solar_battery', 'solar_hybrid'] },
  { name: 'Cold storage room', category: 'Cold chain', description: 'Walk-in cold rooms for farm produce, dairy, fish and medicines.', keywords: ['cold storage', 'cold room', 'cold chain', 'refrigerated', 'warehouse cooling'], energyFit: ['solar_hybrid', 'solar_battery', 'efficiency'] },
  { name: 'Water pump', category: 'Water', description: 'Irrigation and drinking-water pumps.', keywords: ['pump', 'pumps', 'pumping', 'irrigation', 'borewell', 'kusum'], energyFit: ['solar', 'solar_battery', 'efficiency'] },
  { name: 'Water purification (RO) plant', category: 'Water', description: 'Reverse-osmosis drinking water plants for villages, schools and factories.', keywords: ['reverse osmosis', 'ro plant', 'water purification', 'water treatment', 'desalination', 'drinking water'], energyFit: ['solar_hybrid', 'solar_battery'] },
  { name: 'EV charging station', category: 'Mobility', description: 'Chargers for cars, buses, two- and three-wheelers.', keywords: ['ev charging', 'charging station', 'electric vehicle', 'e-mobility', 'electric bus'], energyFit: ['solar', 'solar_hybrid'] },
  { name: 'Street and area lighting', category: 'Lighting', description: 'Street lights, high-mast and campus lighting.', keywords: ['street light', 'street lighting', 'high mast', 'led lighting', 'lighting'], energyFit: ['solar_battery', 'efficiency'] },
  { name: 'Crop and food dryer', category: 'Agro-processing', description: 'Dryers for grain, spices, fish and fruit.', keywords: ['dryer', 'drying', 'dehydrator', 'grain', 'food processing'], energyFit: ['solar_hybrid', 'solar'] },
  { name: 'Telecom tower power', category: 'Telecom', description: 'Power systems for mobile towers and network sites.', keywords: ['telecom tower', 'mobile tower', 'base station', 'telecom site'], energyFit: ['solar_battery', 'solar_hybrid', 'wind_solar'] },
  { name: 'Industrial motors and fans', category: 'Industrial', description: 'Motors, blowers and fans in factories and buildings.', keywords: ['motor', 'motors', 'blower', 'fan', 'hvac', 'ventilation'], energyFit: ['efficiency', 'solar'] },
];

export const PF_STARTER_MARKETS: Omit<PfMarketInput, 'active'>[] = [
  { code: 'telangana', name: 'Telangana', country: 'IN', region: 'South India', keywords: ['telangana', 'hyderabad', 'warangal', 'karimnagar'] },
  { code: 'andhra', name: 'Andhra Pradesh', country: 'IN', region: 'South India', keywords: ['andhra pradesh', 'vijayawada', 'visakhapatnam', 'tirupati'] },
  { code: 'maharashtra', name: 'Maharashtra', country: 'IN', region: 'West India', keywords: ['maharashtra', 'mumbai', 'pune', 'nagpur'] },
  { code: 'gujarat', name: 'Gujarat', country: 'IN', region: 'West India', keywords: ['gujarat', 'ahmedabad', 'surat', 'vadodara'] },
  { code: 'india', name: 'India (national)', country: 'IN', region: 'India', keywords: ['india', 'all india', 'pan india'] },
  { code: 'uae', name: 'UAE (Dubai)', country: 'AE', region: 'Middle East', keywords: ['uae', 'dubai', 'abu dhabi', 'sharjah', 'emirates'] },
  { code: 'saudi', name: 'Saudi Arabia', country: 'SA', region: 'Middle East', keywords: ['saudi', 'riyadh', 'jeddah'] },
  { code: 'east-africa', name: 'East Africa', country: 'KE', region: 'Africa', keywords: ['kenya', 'tanzania', 'uganda', 'ethiopia', 'nairobi'] },
  { code: 'south-asia', name: 'South Asia (Bangladesh, Sri Lanka, Nepal)', country: 'BD', region: 'Asia', keywords: ['bangladesh', 'sri lanka', 'nepal', 'dhaka', 'colombo'] },
];
