/**
 * COLLABIZ Trust Score — one explainable 0–100 score per business, built only from records on COLLABIZ:
 * verification (KYB, GSTIN, profile), delivery and payment records both sides confirmed, executed agreements, reviews,
 * time on the platform, and disputes. Every point has a reason; nothing is self-declared beyond the profile itself.
 * It describes the record so far — it is not a credit rating or a guarantee.
 */
export interface TrustInput {
  kyb: boolean; gstin: boolean; profileComplete: number; ageDays: number;
  delivery: { records: number; onTimeKnown: number; onTime: number };
  payment: { invoices: number; onTimeKnown: number; onTime: number; microPaid: number; microConfirmed: number };
  agreements: number;
  reviews: { count: number; avg: number | null };
  disputes: { open: number; upheld: number; partly: number; notUpheld: number };
}
export interface TrustComponent { key: string; label: string; points: number; max: number; detail: string; tip: string | null }
export type TrustBand = 'highly_trusted' | 'trusted' | 'building' | 'new';
export const TRUST_BAND_LABELS: Record<TrustBand, string> = { highly_trusted: 'Highly trusted', trusted: 'Trusted', building: 'Building trust', new: 'New on COLLABIZ' };
export const TRUST_NOTE = 'Built only from records on COLLABIZ. It describes the track record so far — it is not a credit rating or a guarantee.';
export const trustBand = (score: number): TrustBand => (score >= 80 ? 'highly_trusted' : score >= 60 ? 'trusted' : score >= 40 ? 'building' : 'new');

const r1 = (n: number) => Math.round(n * 10) / 10;
const pctOf = (a: number, b: number) => (b ? Math.round((a / b) * 100) : null);

export function computeTrust(x: TrustInput) {
  const c: TrustComponent[] = [];
  // Identity (20)
  const idPts = (x.kyb ? 14 : 0) + (x.gstin ? 3 : 0) + 3 * Math.max(0, Math.min(1, x.profileComplete));
  c.push({ key: 'identity', label: 'Verified identity', points: r1(idPts), max: 20,
    detail: [x.kyb ? 'Business verified (KYB)' : 'Business not yet verified', x.gstin ? 'GSTIN on file' : 'No GSTIN', `profile ${Math.round(x.profileComplete * 100)}% complete`].join(' · '),
    tip: !x.kyb ? 'Complete business verification (KYB) — it is the largest single part of the score.' : !x.gstin ? 'Add your GSTIN to your business profile.' : x.profileComplete < 1 ? 'Complete your profile: headline, sectors and service regions.' : null });
  // Delivery (25)
  const dF = Math.min(1, x.delivery.records / 10);
  const dRate = x.delivery.onTimeKnown ? x.delivery.onTime / x.delivery.onTimeKnown : 0.75;
  const dPct = pctOf(x.delivery.onTime, x.delivery.onTimeKnown);
  c.push({ key: 'delivery', label: 'Delivery record', points: r1(25 * dF * dRate), max: 25,
    detail: x.delivery.records ? `${x.delivery.records} delivery records confirmed by clients${dPct != null ? ` · ${dPct}% on time` : ''}` : 'No confirmed deliveries yet',
    tip: !x.delivery.records ? 'Deliver a first milestone, micro-contract or XCHANGE delivery and have the client confirm it.' : dPct != null && dPct < 80 ? 'Several deliveries were late — agree realistic dates and submit early.' : x.delivery.records < 10 ? 'More confirmed deliveries raise this part (full marks from 10).' : null });
  // Payment (20)
  const payN = x.payment.invoices + x.payment.microConfirmed;
  const pF = Math.min(1, payN / 8);
  const pDen = x.payment.onTimeKnown + x.payment.microPaid;
  const pRate = pDen ? (x.payment.onTime + x.payment.microConfirmed) / pDen : 0.75;
  const pPct = pDen ? Math.round(pRate * 100) : null;
  c.push({ key: 'payment', label: 'Payment record', points: r1(20 * pF * pRate), max: 20,
    detail: payN ? `${payN} payments to suppliers and workers${pPct != null ? ` · ${pPct}% on time or confirmed` : ''}` : 'No payments recorded yet',
    tip: !payN ? 'Pay a supplier invoice or a micro-contract through COLLABIZ and record it.' : pPct != null && pPct < 80 ? 'Pay invoices by their due date — late payments lower this part.' : null });
  // Agreements (10)
  c.push({ key: 'agreements', label: 'Signed agreements', points: r1(10 * Math.min(1, x.agreements / 5)), max: 10,
    detail: x.agreements ? `${x.agreements} contracts or commitments signed by every party` : 'No signed agreements yet',
    tip: x.agreements < 5 ? 'Put collaborations into signed agreements in Contracts.' : null });
  // Reviews (15)
  const rv = x.reviews.avg == null ? 0 : 15 * Math.min(1, x.reviews.count / 3) * ((x.reviews.avg - 1) / 4);
  c.push({ key: 'reviews', label: 'Reviews from partners', points: r1(Math.max(0, rv)), max: 15,
    detail: x.reviews.count ? `${x.reviews.count} review${x.reviews.count === 1 ? '' : 's'} · average ${x.reviews.avg!.toFixed(1)} of 5` : 'No reviews yet',
    tip: !x.reviews.count ? 'Ask the businesses you worked with to leave a review.' : x.reviews.count < 3 ? 'Reviews count fully from three.' : null });
  // Time on COLLABIZ (10)
  c.push({ key: 'tenure', label: 'Time on COLLABIZ', points: r1(10 * Math.min(1, x.ageDays / 365)), max: 10,
    detail: x.ageDays < 31 ? 'Joined this month' : `${Math.floor(x.ageDays / 30)} months on COLLABIZ`, tip: null });
  // Disputes (penalty, up to −30)
  const pen = Math.min(30, x.disputes.upheld * 10 + x.disputes.partly * 5 + x.disputes.open * 2);
  c.push({ key: 'disputes', label: 'Disputes', points: -pen, max: 0,
    detail: x.disputes.upheld + x.disputes.partly + x.disputes.open + x.disputes.notUpheld ? `${x.disputes.upheld} upheld · ${x.disputes.partly} partly upheld · ${x.disputes.open} open · ${x.disputes.notUpheld} not upheld against you` : 'No disputes against this business',
    tip: x.disputes.open ? 'Resolve open disputes in the Resolution centre.' : null });
  const score = Math.max(0, Math.min(100, Math.round(c.reduce((s, k) => s + k.points, 0))));
  const evidence = x.delivery.records + payN + x.agreements + x.reviews.count;
  const band = trustBand(score);
  return { score, band, bandLabel: TRUST_BAND_LABELS[band], confidence: evidence >= 15 ? 'high' as const : evidence >= 5 ? 'medium' as const : 'limited' as const, evidence, components: c,
    tips: c.map((k) => k.tip).filter((t): t is string => !!t).slice(0, 4), note: TRUST_NOTE };
}
export type TrustResult = ReturnType<typeof computeTrust>;
