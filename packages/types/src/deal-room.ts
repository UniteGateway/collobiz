/**
 * Deal dashboard (one page per business deal): the owner's return projection, a risk meter worked out from the facts on
 * the page, the protections offered, a market study with its sources, a documents vault, pictures and videos, and an
 * online session with the Unite team.
 *
 * Nothing here is a forecast by COLLABIZ. The return chart draws the owner's own figures; the risk meter adds up facts
 * the page shows (each one listed with its effect), and both say so wherever they are shown.
 */
import { z } from 'zod';

/** The owner's projection, in whole rupees per month. */
export const DealRoiSchema = z.object({
  investment: z.number().int().positive().max(1e11),
  monthlyRevenue: z.number().int().min(0).max(1e10),
  monthlyCost: z.number().int().min(0).max(1e10),
  /** Months before the first earnings (setting up). */
  startMonth: z.number().int().min(0).max(36).default(0),
  /** How many months the chart covers. */
  horizonMonths: z.number().int().min(12).max(120).default(36),
  /** Where the figures come from, in the owner's words (for example: "average of our 14 running stores, FY 2025-26"). */
  basis: z.string().trim().min(10, 'Say where these figures come from').max(600),
});
export type DealRoi = z.infer<typeof DealRoiSchema>;

export const SECURITY_KINDS = [
  { code: 'refundable_deposit', label: 'Refundable security deposit' },
  { code: 'bank_guarantee', label: 'Bank guarantee' },
  { code: 'escrow', label: 'Escrow account' },
  { code: 'buy_back', label: 'Buy-back of stock or equipment' },
  { code: 'collateral', label: 'Collateral or charge on assets' },
  { code: 'insurance', label: 'Insurance cover' },
  { code: 'exclusive_territory', label: 'Exclusive territory' },
  { code: 'exit_clause', label: 'Exit clause with refund' },
  { code: 'other', label: 'Other protection' },
] as const;
export const SECURITY_CODES = SECURITY_KINDS.map((s) => s.code) as unknown as [string, ...string[]];
export const securityLabel = (c: string) => SECURITY_KINDS.find((s) => s.code === c)?.label ?? c;

export const MarketStudySchema = z.object({
  size: z.string().trim().max(1200).optional(),
  demand: z.string().trim().max(1200).optional(),
  competition: z.string().trim().max(1200).optional(),
  location: z.string().trim().max(1200).optional(),
  sources: z.array(z.object({ label: z.string().trim().min(2).max(160), url: z.string().trim().url().max(500).optional() })).max(12).default([]),
});

const VIDEO_HOST = /^https:\/\/(www\.)?(youtube\.com|youtu\.be|vimeo\.com|player\.vimeo\.com)\//i;
export const DealDashboardSchema = z.object({
  roi: DealRoiSchema.nullable().optional(),
  securities: z.array(z.object({ kind: z.enum(SECURITY_CODES), detail: z.string().trim().min(5).max(600), value: z.string().trim().max(80).optional() })).max(12).optional(),
  market: MarketStudySchema.nullable().optional(),
  videos: z.array(z.object({ title: z.string().trim().min(2).max(120), url: z.string().trim().regex(VIDEO_HOST, 'Use a YouTube or Vimeo link') })).max(8).optional(),
  expertAvailable: z.boolean().optional(),
});
export type DealDashboardInput = z.infer<typeof DealDashboardSchema>;

export const DEAL_FILE_KINDS = [
  { code: 'presentation', label: 'Presentation' },
  { code: 'pitch_deck', label: 'Pitch deck' },
  { code: 'agreement', label: 'Agreement' },
  { code: 'brochure', label: 'Brochure' },
  { code: 'financials', label: 'Financials' },
  { code: 'licence', label: 'Licence or certificate' },
  { code: 'image', label: 'Picture' },
  { code: 'other', label: 'Other document' },
] as const;
export const DEAL_FILE_CODES = DEAL_FILE_KINDS.map((s) => s.code) as unknown as [string, ...string[]];
export const dealFileLabel = (c: string) => DEAL_FILE_KINDS.find((s) => s.code === c)?.label ?? c;
/** Who can open a file: anyone; any signed-in business; or only a business whose interest the owner accepted. */
export const DEAL_FILE_ACCESS = { public: 'Anyone', members: 'Signed-in businesses', after_connect: 'After your interest is accepted' } as const;
export type DealFileAccess = keyof typeof DEAL_FILE_ACCESS;
/** The usual access for each kind (the owner can change it). Agreements are never open to everyone. */
export const defaultFileAccess = (kind: string): DealFileAccess => (kind === 'agreement' || kind === 'financials' ? 'after_connect' : kind === 'brochure' || kind === 'image' ? 'public' : 'members');

export const ExpertRequestSchema = z.object({
  topic: z.string().trim().min(10, 'Say in a sentence what you want advice on').max(1000),
  preferred: z.array(z.string().datetime({ offset: true })).min(1, 'Choose at least one time').max(3),
});
export const ExpertScheduleSchema = z.object({ startsAt: z.string().datetime({ offset: true }), minutes: z.number().int().min(15).max(120).default(30), note: z.string().trim().max(600).optional() });
export const EXPERT_STATUS_LABELS: Record<string, string> = { requested: 'Requested', scheduled: 'Scheduled', done: 'Done', cancelled: 'Cancelled' };

// ---------------------------------------------------------------------------------------------------------------- return
export interface RoiPoint { month: number; cumulative: number }
export interface RoiSummary { monthlyNet: number; paybackMonth: number | null; totalNet: number; roiPercent: number; points: RoiPoint[] }

/** The owner's figures month by month: money out at month 0, then the monthly net from the first earning month. */
export function roiProjection(r: DealRoi): RoiSummary {
  const monthlyNet = r.monthlyRevenue - r.monthlyCost;
  const points: RoiPoint[] = [{ month: 0, cumulative: -r.investment }];
  let cum = -r.investment; let payback: number | null = null;
  for (let m = 1; m <= r.horizonMonths; m++) {
    if (m > r.startMonth) cum += monthlyNet;
    points.push({ month: m, cumulative: cum });
    if (payback === null && cum >= 0) payback = m;
  }
  const totalNet = cum + r.investment;
  return { monthlyNet, paybackMonth: payback, totalNet, roiPercent: Math.round(((cum) / r.investment) * 1000) / 10, points };
}

// ---------------------------------------------------------------------------------------------------------------- risk
export interface RiskFacts {
  owner: 'unite' | 'verified' | 'unverified' | 'public_page';
  upfrontRequired: boolean;
  securities: number;
  roi: { paybackMonth: number | null; checked: boolean } | null;
  marketSources: number;
  hasAgreement: boolean;
  documents: number;
  regulated: boolean;
}
export interface RiskFactor { label: string; effect: number }
export interface RiskMeter { score: number; band: 'lower' | 'medium' | 'higher'; bandLabel: string; factors: RiskFactor[]; note: string }

/**
 * A guide from the facts on the page: starts at 50, each fact moves it, kept between 5 and 95. Every factor is
 * returned with its effect so the viewer sees exactly why. Lower is safer.
 */
export function riskMeter(f: RiskFacts): RiskMeter {
  const out: RiskFactor[] = [];
  const add = (label: string, effect: number) => out.push({ label, effect });
  if (f.owner === 'unite') add('Offered by a Unite Group company', -15);
  else if (f.owner === 'verified') add('Owner’s business is verified (KYB)', -10);
  else if (f.owner === 'public_page') add('Found on a public page; the owner is not a COLLABIZ member', 15);
  else add('Owner’s business is not verified yet', 15);
  if (f.upfrontRequired) add('Asks for money up front', 15);
  if (f.securities > 0) add(`${f.securities} protection${f.securities > 1 ? 's' : ''} offered (deposit, guarantee …)`, -Math.min(24, f.securities * 8));
  else add('No protection offered for your money', 10);
  if (!f.roi) add('No return projection given', 10);
  else {
    if (f.roi.paybackMonth === null) add('The owner’s figures do not pay back within the period shown', 15);
    else if (f.roi.paybackMonth > 36) add(`Pays back only after ${f.roi.paybackMonth} months (owner’s figures)`, 10);
    else if (f.roi.paybackMonth <= 18) add(`Pays back in ${f.roi.paybackMonth} months (owner’s figures)`, -5);
    if (f.roi.checked) add('Return figures checked by the Unite team', -5);
  }
  if (f.marketSources > 0) add('Market study names its sources', -5);
  else add('No market study with sources', 5);
  if (f.hasAgreement) add('Draft agreement available to read', -5);
  else if (f.documents === 0) add('No documents shared yet', 5);
  if (f.regulated) add('Sale, acquisition or investment: needs a licensed adviser', 10);
  const score = Math.max(5, Math.min(95, 50 + out.reduce((t, x) => t + x.effect, 0)));
  const band = score <= 33 ? 'lower' : score <= 66 ? 'medium' : 'higher';
  return { score, band, bandLabel: band === 'lower' ? 'Lower risk' : band === 'medium' ? 'Medium risk' : 'Higher risk', factors: out,
    note: 'Worked out from the facts on this page only. It is a guide, not investment advice: read the documents and take your own advice before you commit money.' };
}
