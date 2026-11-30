/**
 * COLLABIZ Business Intelligence Engine (BIE): shared vocabulary for opportunities found at official sources.
 *
 * Nothing here invents data. Missing values are shown as "Not disclosed". The quality score measures how complete
 * and well-sourced the information is, not the chance of winning.
 */

export const NOT_DISCLOSED = 'Not disclosed';

/** Opportunity categories (an item can have several, e.g. a solar tender is both "tender" and "energy"). */
export const BIE_CATEGORIES = [
  { code: 'tender', label: 'Government tenders', short: 'Tenders' },
  { code: 'collaboration', label: 'Business collaborations', short: 'Partner' },
  { code: 'investment', label: 'Investment opportunities', short: 'Invest' },
  { code: 'trade', label: 'Import and export', short: 'Export' },
  { code: 'manufacturing', label: 'Manufacturing and OEM', short: 'OEM' },
  { code: 'energy', label: 'Renewable energy', short: 'Energy' },
  { code: 'commission', label: 'Commission opportunities', short: 'Earn' },
  { code: 'franchise', label: 'Franchise and dealership', short: 'Franchise' },
  { code: 'acquisition', label: 'Company acquisitions', short: 'Acquire' },
  { code: 'product', label: 'New product opportunities', short: 'Products' },
  { code: 'subcontracting', label: 'Subcontracting (awarded contracts)', short: 'Subcontract' },
  { code: 'event', label: 'Business events', short: 'Events' },
] as const;
export type BieCategory = (typeof BIE_CATEGORIES)[number]['code'];
export const bieCategoryLabel = (c: string) => BIE_CATEGORIES.find((x) => x.code === c)?.label ?? c;

/** The 12 specialised agents. `categories` are what each one looks for; the last two work on every item. */
export const BIE_AGENTS = [
  { code: 'tender', name: 'Tender AI', job: 'Global tenders, EOI, RFP and RFQ', categories: ['tender'] },
  { code: 'trade', name: 'Trade AI', job: 'Importers, exporters and bulk requirements', categories: ['trade'] },
  { code: 'investment', name: 'Investment AI', job: 'Investors, funding and project finance', categories: ['investment'] },
  { code: 'energy', name: 'Energy AI', job: 'Solar, wind, BESS and power projects', categories: ['energy'] },
  { code: 'partnership', name: 'Partnership AI', job: 'Joint ventures and business collaborations', categories: ['collaboration'] },
  { code: 'innovation', name: 'Innovation AI', job: 'New product combinations and technology', categories: ['product'] },
  { code: 'commission', name: 'Commission AI', job: 'Referral and authorised earning opportunities', categories: ['commission'] },
  { code: 'market', name: 'Market AI', job: 'Product demand, prices and competitor analysis', categories: ['manufacturing', 'franchise'] },
  { code: 'acquisition', name: 'Acquisition AI', job: 'Companies, factories and assets for sale', categories: ['acquisition'] },
  { code: 'event', name: 'Event AI', job: 'Exhibitions, trade fairs and business summits', categories: ['event'] },
  { code: 'verification', name: 'Verification AI', job: 'Source checks, duplicate removal and quality score', categories: [] },
  { code: 'matching', name: 'Matching AI', job: 'Matches opportunities with members', categories: [] },
] as const;

/** How much each kind of source can be relied on (points out of 30). */
export const SOURCE_RELIABILITY = { official_api: 30, official_portal: 28, member_post: 15, other: 8 } as const;
export type SourceReliability = keyof typeof SOURCE_RELIABILITY;

export interface QualityInput {
  reliability: SourceReliability;
  organisation: string | null;
  refNo: string | null;
  publishedOn: string | null;
  closesOn: string | null;
  lastCheckedAt?: Date | string | null;
  country: string | null;
  summary: string | null;
  valueAmount: number | null;
  quantity: string | null;
  eligibility: string | null;
  documents: number;
  contact: boolean;
}
export interface QualityScore { total: number; parts: { source: number; company: number; freshness: number; completeness: number; clarity: number } }
export const QUALITY_NOTE = 'Quality measures how complete and well-sourced the information is — not the chance of winning.';
export const QUALITY_MAX = { source: 30, company: 25, freshness: 15, completeness: 15, clarity: 15 } as const;

/** Quality score 0–100: source 30, company 25, freshness 15, completeness 15, commercial clarity 15. */
export function qualityScore(i: QualityInput, now = new Date()): QualityScore {
  const source = SOURCE_RELIABILITY[i.reliability] ?? 0;
  // The buyer is named by an official source (20); a reference number adds traceability (5).
  const company = (i.organisation ? (i.reliability.startsWith('official') ? 20 : 10) : 0) + (i.refNo ? 5 : 0);
  const ref = i.publishedOn ?? (i.lastCheckedAt ? String(i.lastCheckedAt).slice(0, 10) : null);
  const age = ref ? Math.max(0, (now.getTime() - new Date(`${ref.slice(0, 10)}T00:00:00Z`).getTime()) / 86400000) : null;
  const freshness = age == null ? 5 : age <= 7 ? 15 : age <= 30 ? 10 : age <= 90 ? 5 : 2;
  const fields = [i.organisation, i.refNo, i.publishedOn, i.closesOn, i.country, i.summary];
  const completeness = Math.round((fields.filter(Boolean).length / fields.length) * 12) + (i.documents > 0 ? 3 : 0);
  const clarity = (i.valueAmount != null ? 5 : 0) + (i.closesOn ? 4 : 0) + (i.quantity || i.eligibility ? 3 : 0) + (i.contact ? 3 : 0);
  const parts = { source, company: Math.min(company, 25), freshness, completeness: Math.min(completeness, 15), clarity: Math.min(clarity, 15) };
  return { total: Object.values(parts).reduce((a, b) => a + b, 0), parts };
}
export const qualityBand = (n: number) => (n >= 80 ? 'High' : n >= 60 ? 'Good' : n >= 40 ? 'Fair' : 'Low');

/** Member relevance (explained). Uses the member's Finder answers: business types, goals, sectors and state. */
export interface BieMatchProfile { businessTypes: string[]; goals: string[]; sectors: string[]; state: string | null; country?: string | null }
export interface BieMatchTarget { businessTypes: string[]; goals: string[]; sector: string | null; state: string | null; country: string | null; categories: string[] }
export function matchOpportunity(p: BieMatchProfile, t: BieMatchTarget): { score: number; label: 'Strong fit' | 'Good fit' | 'Possible fit' | null; reasons: string[] } {
  const reasons: string[] = [];
  let s = 0;
  const types = t.businessTypes.filter((x) => p.businessTypes.includes(x));
  if (types.length) { s += 40; reasons.push('Suits your type of business'); }
  const goals = t.goals.filter((x) => p.goals.includes(x));
  if (goals.length) { s += 25; reasons.push('Matches what you want to achieve'); }
  if (t.sector && p.sectors.includes(t.sector)) { s += 20; reasons.push('In your sector'); }
  if (t.state && p.state === t.state) { s += 15; reasons.push('In your state'); }
  else if (t.country && p.country && t.country === p.country) { s += 10; reasons.push('In your country'); }
  const score = Math.min(s, 100);
  return { score, label: score >= 65 ? 'Strong fit' : score >= 40 ? 'Good fit' : score >= 20 ? 'Possible fit' : null, reasons };
}

/** Formats a disclosed value, or says it was not disclosed. Never estimates. */
export function bieValue(amount: number | null | undefined, currency: string | null | undefined) {
  if (amount == null || !(amount > 0)) return NOT_DISCLOSED;
  const cur = currency ?? '';
  if (cur === 'INR') return amount >= 1e7 ? `₹${(amount / 1e7).toFixed(2)} Cr` : amount >= 1e5 ? `₹${(amount / 1e5).toFixed(1)} L` : `₹${Math.round(amount).toLocaleString('en-IN')}`;
  const m = amount >= 1e9 ? `${(amount / 1e9).toFixed(2)} bn` : amount >= 1e6 ? `${(amount / 1e6).toFixed(2)} m` : Math.round(amount).toLocaleString('en-GB');
  return `${cur} ${m}`.trim();
}

/** ISO-3 country codes used by the sources, to names and flags. */
const COUNTRY: Record<string, [string, string]> = {
  IND: ['India', 'IN'], AUT: ['Austria', 'AT'], BEL: ['Belgium', 'BE'], BGR: ['Bulgaria', 'BG'], HRV: ['Croatia', 'HR'], CYP: ['Cyprus', 'CY'], CZE: ['Czechia', 'CZ'],
  DNK: ['Denmark', 'DK'], EST: ['Estonia', 'EE'], FIN: ['Finland', 'FI'], FRA: ['France', 'FR'], DEU: ['Germany', 'DE'], GRC: ['Greece', 'GR'], HUN: ['Hungary', 'HU'],
  IRL: ['Ireland', 'IE'], ITA: ['Italy', 'IT'], LVA: ['Latvia', 'LV'], LTU: ['Lithuania', 'LT'], LUX: ['Luxembourg', 'LU'], MLT: ['Malta', 'MT'], NLD: ['Netherlands', 'NL'],
  POL: ['Poland', 'PL'], PRT: ['Portugal', 'PT'], ROU: ['Romania', 'RO'], SVK: ['Slovakia', 'SK'], SVN: ['Slovenia', 'SI'], ESP: ['Spain', 'ES'], SWE: ['Sweden', 'SE'],
  NOR: ['Norway', 'NO'], CHE: ['Switzerland', 'CH'], GBR: ['United Kingdom', 'GB'], ISL: ['Iceland', 'IS'], MKD: ['North Macedonia', 'MK'], SRB: ['Serbia', 'RS'], ALB: ['Albania', 'AL'],
  MNE: ['Montenegro', 'ME'], UKR: ['Ukraine', 'UA'], MDA: ['Moldova', 'MD'], TUR: ['Türkiye', 'TR'],
  USA: ['United States', 'US'], CAN: ['Canada', 'CA'], MEX: ['Mexico', 'MX'], BRA: ['Brazil', 'BR'], ARG: ['Argentina', 'AR'], COL: ['Colombia', 'CO'], PER: ['Peru', 'PE'],
  KEN: ['Kenya', 'KE'], NGA: ['Nigeria', 'NG'], ETH: ['Ethiopia', 'ET'], GHA: ['Ghana', 'GH'], TZA: ['Tanzania', 'TZ'], UGA: ['Uganda', 'UG'], ZAF: ['South Africa', 'ZA'],
  EGY: ['Egypt', 'EG'], MAR: ['Morocco', 'MA'], RWA: ['Rwanda', 'RW'], ZMB: ['Zambia', 'ZM'], MOZ: ['Mozambique', 'MZ'], SEN: ['Senegal', 'SN'], CIV: ["Côte d'Ivoire", 'CI'],
  BGD: ['Bangladesh', 'BD'], NPL: ['Nepal', 'NP'], LKA: ['Sri Lanka', 'LK'], PAK: ['Pakistan', 'PK'], BTN: ['Bhutan', 'BT'], MDV: ['Maldives', 'MV'], AFG: ['Afghanistan', 'AF'],
  IDN: ['Indonesia', 'ID'], VNM: ['Viet Nam', 'VN'], PHL: ['Philippines', 'PH'], THA: ['Thailand', 'TH'], MYS: ['Malaysia', 'MY'], SGP: ['Singapore', 'SG'], CHN: ['China', 'CN'],
  LBN: ['Lebanon', 'LB'], JOR: ['Jordan', 'JO'], IRQ: ['Iraq', 'IQ'], ARE: ['United Arab Emirates', 'AE'], SAU: ['Saudi Arabia', 'SA'], UZB: ['Uzbekistan', 'UZ'], KAZ: ['Kazakhstan', 'KZ'],
  AUS: ['Australia', 'AU'], JPN: ['Japan', 'JP'], KOR: ['Korea, Republic of', 'KR'],
};
export const bieCountryName = (c: string | null | undefined) => (c ? COUNTRY[c]?.[0] ?? c : null);
/** Flag emoji from an ISO-3 code we know, or from an ISO-2 code. */
export function countryFlag(c: string | null | undefined) {
  const two = c ? (c.length === 2 ? c : COUNTRY[c]?.[1]) : null;
  return two ? String.fromCodePoint(...[...two.toUpperCase()].map((x) => 0x1f1a5 + x.charCodeAt(0))) : '🌐';
}
/** Country names as written by the World Bank, to ISO-3 (only the ones we need for flags; others keep their name). */
export function countryCode(name: string | null | undefined) {
  if (!name) return null;
  const hit = Object.entries(COUNTRY).find(([, [n]]) => n.toLowerCase() === name.trim().toLowerCase());
  return hit?.[0] ?? name.trim();
}
