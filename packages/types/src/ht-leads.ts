/**
 * Unite Solar — HT consumer leads (confidential). Pure rules shared by the API and the web app: segment each HT
 * consumer (open access, project leasing, rooftop EPC), estimate consumption and a solar size, statuses for visits and
 * leads, and satellite-view helpers. Every rule and threshold is a setting the Unite admin can change; the defaults are
 * starting points, explained in the reasons shown with each consumer.
 */
import { z } from 'zod';

/** Tariff categories as numbered in the DISCOM file (HT-I, HT-II…). Admins can name them in settings. */
export const HT_CATEGORY_ROMAN: Record<number, string> = { 1: 'HT-I', 2: 'HT-II', 3: 'HT-III', 4: 'HT-IV', 5: 'HT-V', 6: 'HT-VI', 7: 'HT-VII', 8: 'HT-VIII', 9: 'HT-IX' };

export const HT_SEGMENTS = ['open_access', 'leasing', 'rooftop_epc'] as const;
export type HtSegment = (typeof HT_SEGMENTS)[number];
export const HT_SEGMENT_LABELS: Record<HtSegment, string> = { open_access: 'Open access', leasing: 'Project leasing (RESCO / OPEX)', rooftop_epc: 'Rooftop EPC' };

export const HT_LEAD_STATUSES = ['new', 'visit_scheduled', 'visited', 'proposal_sent', 'negotiating', 'won', 'lost', 'not_interested'] as const;
export type HtLeadStatus = (typeof HT_LEAD_STATUSES)[number];
export const HT_LEAD_STATUS_LABELS: Record<HtLeadStatus, string> = { new: 'New', visit_scheduled: 'Visit scheduled', visited: 'Visited', proposal_sent: 'Proposal sent', negotiating: 'Negotiating', won: 'Won', lost: 'Lost', not_interested: 'Not interested' };

export const HT_VISIT_STATUSES = ['scheduled', 'completed', 'cancelled', 'no_show'] as const;
export const HT_EXISTING_SOLAR = ['unknown', 'none', 'rooftop', 'ground', 'open_access'] as const;
export const HT_EXISTING_SOLAR_LABELS: Record<(typeof HT_EXISTING_SOLAR)[number], string> = { unknown: 'Not checked yet', none: 'No solar', rooftop: 'Has rooftop solar', ground: 'Has ground-mounted solar', open_access: 'Already buys open-access solar' };

export interface HtSettings {
  /** How ENERGY_SALES in the DISCOM file is measured. */
  salesPeriod: 'monthly' | 'annual';
  /** Open access: contracted demand at or above this (kVA). */
  openAccessMinKva: number;
  /** Green-energy open access eligibility shown as a flag (kVA). */
  greenOpenAccessMinKva: number;
  /** Leasing: government consumers, or monthly use at or above this (kWh). */
  leasingGovt: boolean; leasingMinMonthlyKwh: number;
  /** Share of annual consumption the plant is sized for, per segment. */
  offsetShare: Record<HtSegment, number>;
  /** Rooftop plants are capped at this share of contracted demand (kVA ≈ kW). */
  rooftopCapOfCmd: number;
  /** Energy charge per kWh by HT category (₹) — set from the current tariff order; blank = savings not shown. */
  tariffByCategory: Record<string, number | null>;
  categoryNames: Record<string, string>;
  /** Leasing / RESCO tariff as a discount on the energy charge (0.2 = 20% cheaper). */
  leasingDiscount: number;
  /** Open access: landed charges per kWh on top of the generator tariff (₹) and the generator tariff itself. */
  openAccessChargesPerKwh: number; openAccessTariff: number | null;
  /** Hours an unlock lasts. */
  unlockHours: number;
}

export const DEFAULT_HT_SETTINGS: HtSettings = {
  salesPeriod: 'monthly', openAccessMinKva: 1000, greenOpenAccessMinKva: 100, leasingGovt: true, leasingMinMonthlyKwh: 50_000,
  offsetShare: { open_access: 0.5, leasing: 0.4, rooftop_epc: 0.3 }, rooftopCapOfCmd: 0.8,
  tariffByCategory: {}, categoryNames: {}, leasingDiscount: 0.2, openAccessChargesPerKwh: 0, openAccessTariff: null, unlockHours: 4,
};

export const HtSettingsSchema = z.object({
  salesPeriod: z.enum(['monthly', 'annual']),
  openAccessMinKva: z.number().min(0).max(1e6), greenOpenAccessMinKva: z.number().min(0).max(1e6),
  leasingGovt: z.boolean(), leasingMinMonthlyKwh: z.number().min(0).max(1e9),
  offsetShare: z.object({ open_access: z.number().min(0).max(1), leasing: z.number().min(0).max(1), rooftop_epc: z.number().min(0).max(1) }),
  rooftopCapOfCmd: z.number().min(0).max(2),
  tariffByCategory: z.record(z.string(), z.number().min(0).max(50).nullable()),
  categoryNames: z.record(z.string(), z.string().trim().max(80)),
  leasingDiscount: z.number().min(0).max(0.9),
  openAccessChargesPerKwh: z.number().min(0).max(50), openAccessTariff: z.number().min(0).max(50).nullable(),
  unlockHours: z.number().int().min(1).max(12),
});

export interface HtConsumerFacts { cmdKva: number | null; monthlyKwh: number | null; govt: boolean; category: number | null }

/** Monthly kWh from the source value according to settings. */
export const htMonthlyKwh = (energySales: number | null | undefined, s: HtSettings) => (energySales == null || !Number.isFinite(energySales) ? null : s.salesPeriod === 'annual' ? energySales / 12 : energySales);

/** Segment with the reasons, so a team member can see why a consumer is in a list. */
export function htSegment(c: HtConsumerFacts, s: HtSettings): { segment: HtSegment; reasons: string[]; greenOpenAccess: boolean } {
  const reasons: string[] = [];
  const goa = (c.cmdKva ?? 0) >= s.greenOpenAccessMinKva;
  if ((c.cmdKva ?? 0) >= s.openAccessMinKva) {
    reasons.push(`Contracted demand ${c.cmdKva} kVA ≥ ${s.openAccessMinKva} kVA — large enough for open access`);
    return { segment: 'open_access', reasons, greenOpenAccess: goa };
  }
  if (s.leasingGovt && c.govt) { reasons.push('Government consumer — leasing / RESCO avoids capital budgets'); return { segment: 'leasing', reasons, greenOpenAccess: goa }; }
  if ((c.monthlyKwh ?? 0) >= s.leasingMinMonthlyKwh) { reasons.push(`Uses about ${Math.round(c.monthlyKwh!).toLocaleString('en-IN')} kWh a month (≥ ${s.leasingMinMonthlyKwh.toLocaleString('en-IN')}) — suits a leasing / RESCO plant`); return { segment: 'leasing', reasons, greenOpenAccess: goa }; }
  reasons.push(`Contracted demand ${c.cmdKva ?? '—'} kVA and ${c.monthlyKwh != null ? `about ${Math.round(c.monthlyKwh).toLocaleString('en-IN')} kWh a month` : 'consumption not stated'} — rooftop EPC`);
  return { segment: 'rooftop_epc', reasons, greenOpenAccess: goa };
}

/** Approximate consumption and a solar size for the segment. yieldKwhPerKwp is annual (e.g. 1,500 in Telangana). */
export function htEstimate(c: HtConsumerFacts, segment: HtSegment, s: HtSettings, yieldKwhPerKwp: number) {
  const annualKwh = c.monthlyKwh != null ? c.monthlyKwh * 12 : null;
  const share = s.offsetShare[segment];
  let kwp = annualKwh != null && yieldKwhPerKwp > 0 ? (annualKwh * share) / yieldKwhPerKwp : null;
  const notes: string[] = [];
  if (kwp != null && segment === 'rooftop_epc' && c.cmdKva) {
    const cap = c.cmdKva * s.rooftopCapOfCmd;
    if (kwp > cap) { kwp = cap; notes.push(`Capped at ${Math.round(s.rooftopCapOfCmd * 100)}% of contracted demand (${Math.round(cap)} kW)`); }
  }
  if (kwp != null) kwp = Math.max(0, Math.round(kwp));
  if (annualKwh == null) notes.push('Consumption not in the source — confirm at the visit');
  notes.push('Roof or land area decides the final size — confirm at the visit');
  return { monthlyKwh: c.monthlyKwh, annualKwh, offsetShare: share, kwp, annualGenerationKwh: kwp != null ? kwp * yieldKwhPerKwp : null, notes };
}

/** Satellite helpers (coordinates only — no names or addresses leave COLLABIZ). */
export const satelliteLink = (lat: number, lng: number) => `https://www.google.com/maps/@?api=1&map_action=map&center=${lat.toFixed(6)},${lng.toFixed(6)}&zoom=19&basemap=satellite`;
/** Web-Mercator tile numbers for a point (for an admin-configured tile service). */
export function tileOf(lat: number, lng: number, z: number) {
  const n = 2 ** z; const r = (lat * Math.PI) / 180;
  return { x: Math.floor(((lng + 180) / 360) * n), y: Math.floor(((1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2) * n), z };
}
/** Reads "17.44, 78.38", a Google Maps link (@lat,lng or ?q=lat,lng) or a plus-code-free URL into coordinates. */
export function parseLatLng(input: string): { lat: number; lng: number } | null {
  const m = input.match(/(-?\d{1,2}\.\d{3,})\s*,\s*(-?\d{1,3}\.\d{3,})/);
  if (!m) return null;
  const lat = Number(m[1]), lng = Number(m[2]);
  return Math.abs(lat) <= 90 && Math.abs(lng) <= 180 ? { lat, lng } : null;
}

/** Shows only the last digits (used in lists; full values need "Show contact", which is logged). */
export const maskTail = (v: string | null | undefined, keep = 3) => (!v ? '' : v.length <= keep ? '•'.repeat(v.length) : `${'•'.repeat(Math.min(6, v.length - keep))}${v.slice(-keep)}`);

export const HtVisitSchema = z.object({
  scheduledAt: z.string().datetime({ offset: true }),
  agentUserId: z.string().uuid().optional(),
  notes: z.string().trim().max(2000).optional(),
});
export const HtVisitOutcomeSchema = z.object({
  status: z.enum(['completed', 'cancelled', 'no_show']),
  existingSolar: z.enum(HT_EXISTING_SOLAR).optional(),
  existingSolarKw: z.number().min(0).max(1_000_000).nullable().optional(),
  roofAreaSqm: z.number().min(0).max(10_000_000).nullable().optional(),
  lat: z.number().min(-90).max(90).nullable().optional(), lng: z.number().min(-180).max(180).nullable().optional(),
  interest: z.enum(['high', 'medium', 'low', 'none']).optional(),
  notes: z.string().trim().max(4000).optional(),
});

/**
 * Automatic proposal for one HT consumer. Every figure comes from the consumer's record, the Unite Solar rate card and
 * the HT settings; a missing tariff means savings are not shown (never guessed). Indicative — confirm at the visit.
 */
export interface HtProposalInput {
  segment: HtSegment; kwp: number; yieldKwhPerKwp: number; degradationPct: number; years: number;
  /** EPC price per Wp before GST (₹) and GST share (0.089). */
  epcPerWp: number; gstPct: number;
  energyCharge: number | null;        // ₹/kWh avoided (current HT energy charge)
  tariffEscalationPct: number;
  leasingDiscount: number;            // leasing: tariff = energy charge × (1 − discount)
  openAccessTariff: number | null; openAccessChargesPerKwh: number;
  annualConsumptionKwh: number | null;
}
export function htProposal(p: HtProposalInput) {
  const gen1 = p.kwp * p.yieldKwhPerKwp;
  const gens = Array.from({ length: p.years }, (_, i) => gen1 * Math.pow(1 - p.degradationPct, i));
  const lifetimeKwh = gens.reduce((a, b) => a + b, 0);
  const capexExGst = p.kwp * 1000 * p.epcPerWp;
  const capex = capexExGst * (1 + p.gstPct);
  const share = p.annualConsumptionKwh ? gen1 / p.annualConsumptionKwh : null;
  const esc = (i: number) => Math.pow(1 + p.tariffEscalationPct, i);
  const out = { segment: p.segment, kwp: p.kwp, year1GenerationKwh: gen1, lifetimeGenerationKwh: lifetimeKwh, shareOfConsumption: share, capex: p.segment === 'rooftop_epc' ? capex : null,
    customerTariff: null as number | null, year1Saving: null as number | null, lifetimeSaving: null as number | null, simplePaybackYears: null as number | null, notes: [] as string[] };
  if (p.energyCharge == null) { out.notes.push('Set the HT energy charge for this category (HT settings) to show savings'); return out; }
  if (p.segment === 'rooftop_epc') {
    const savings = gens.map((g, i) => g * p.energyCharge! * esc(i));
    out.year1Saving = savings[0]; out.lifetimeSaving = savings.reduce((a, b) => a + b, 0) - capex;
    out.simplePaybackYears = savings[0] > 0 ? capex / savings[0] : null;
    out.notes.push('Customer owns the plant (capex). Savings exclude O&M and financing.');
  } else if (p.segment === 'leasing') {
    const t = p.energyCharge * (1 - p.leasingDiscount);
    out.customerTariff = t;
    const savings = gens.map((g, i) => g * (p.energyCharge! - t) * esc(i));
    out.year1Saving = savings[0]; out.lifetimeSaving = savings.reduce((a, b) => a + b, 0);
    out.notes.push(`No capital from the customer: pays ₹${t.toFixed(2)}/kWh (${Math.round(p.leasingDiscount * 100)}% below the energy charge) for the energy used. Developer capex ≈ ₹${Math.round(capex).toLocaleString('en-IN')}.`);
  } else {
    if (p.openAccessTariff == null) { out.notes.push('Set the open-access generator tariff (HT settings) to show savings'); return out; }
    const landed = p.openAccessTariff + p.openAccessChargesPerKwh;
    out.customerTariff = landed;
    const savings = gens.map((g, i) => g * (p.energyCharge! * esc(i) - landed));
    out.year1Saving = savings[0]; out.lifetimeSaving = savings.reduce((a, b) => a + b, 0);
    out.notes.push(`Open access: landed cost ₹${landed.toFixed(2)}/kWh (generator tariff plus charges you set). Charges and eligibility follow the current TGERC orders.`);
  }
  return out;
}
