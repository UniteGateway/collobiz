/**
 * Deal agent: reads one public page a Unite administrator approved (a government notice board, or a company's
 * "dealers / franchise partners wanted" page) and drafts business deals from it. It never publishes: every draft
 * waits in the business-offer checks queue until a person approves it, and keeps its source link.
 *
 * Reading rules (same as the tender feed): robots.txt is honoured, each request names COLLABIZ, one page per run.
 * Items are found by plain rules (RSS/Atom entries, or links whose words say "dealer", "franchise", "joint venture" …).
 * When a language model is configured it tidies each draft (title, short summary, place); without one the rules alone
 * are used. Nothing is invented: a field the page does not give stays empty.
 */
import { OFFER_CATEGORIES, type OfferCategory } from '@collabiz/types';
import { llmAvailable, llmJson, llmText } from '../../common/llm';
import { robotsAllows } from '../web-feed/parsers';

export const DEAL_AGENT_UA = 'COLLABIZ-DealAgent/1.0 (+business deals for review by the Unite team; one request per source per run)';

export interface DealDraft { title: string; summary: string; link: string; category: OfferCategory; sector: string; city: string | null; region: string | null }

/** Words that mark a business deal, most specific first. A candidate with none of them is skipped. */
const RULES: [OfferCategory, RegExp][] = [
  ['franchise', /\bfranchis(e|ee|ing)\b/i],
  ['dealership', /\bdealers?(hip)?\b|\bdealers? wanted\b/i],
  ['distribution', /\bdistribut(or|ors|ion)\b|\bstockists?\b|\bc\s*&\s*f agents?\b/i],
  ['joint_venture', /\bjoint venture\b|\bjv partner\b/i],
  ['strategic_partnership', /\b(strategic|channel|implementation|technology) partners?\b|\bpartners? wanted\b|\bexpression of interest\b|\beoi\b/i],
  ['solar_epc', /\bsolar\b.*\b(epc|installer|installation|rooftop)\b|\b(epc|rooftop)\b.*\bsolar\b/i],
  ['oem_private_label', /\boem\b|\bprivate label\b|\bcontract manufactur/i],
  ['manufacturing', /\bmanufactur(e|er|ers|ing) (partner|unit)s?\b/i],
  ['land_property', /\b(land|plot|warehouse|shed) (lease|partner|jv)\b|\bdevelopment partner\b/i],
  ['warehouse_logistics', /\b(logistics|warehousing|transport) partner/i],
  ['business_for_sale', /\bbusiness for sale\b|\bstake sale\b|\bdisinvest/i],
  ['import_export', /\bimport(er)?s?\b.*\bexport|\bexport(er)?s? wanted\b/i],
];
const LABEL = new Map(OFFER_CATEGORIES.map((c) => [c.code, c.label]));

export function classifyDeal(text: string): OfferCategory | null {
  for (const [code, re] of RULES) if (re.test(text)) return code;
  return null;
}

const decode = (s: string) => s.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1').replace(/<[^>]+>/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
  .replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&nbsp;/g, ' ').replace(/\s+/g, ' ').trim();
const tag = (block: string, name: string) => { const m = block.match(new RegExp(`<${name}[^>]*>([\\s\\S]*?)</${name}>`, 'i')); return m ? decode(m[1]) : ''; };
const abs = (href: string, base: string) => { try { return new URL(href, base).toString(); } catch { return null; } };

/** Candidate items on a page: RSS <item>, Atom <entry>, or links on an HTML page. */
export function candidates(body: string, pageUrl: string): { title: string; text: string; link: string }[] {
  const out: { title: string; text: string; link: string }[] = [];
  const blocks = body.match(/<item[\s>][\s\S]*?<\/item>/gi) ?? body.match(/<entry[\s>][\s\S]*?<\/entry>/gi);
  if (blocks) {
    for (const b of blocks) {
      const title = tag(b, 'title');
      const linkText = tag(b, 'link') || (b.match(/<link[^>]*href="([^"]+)"/i)?.[1] ?? '');
      const link = abs(linkText, pageUrl);
      if (title && link) out.push({ title, text: `${title} ${tag(b, 'description') || tag(b, 'summary') || tag(b, 'content')}`.trim(), link });
    }
    return out;
  }
  for (const m of body.matchAll(/<a\s[^>]*href="([^"#]+)"[^>]*>([\s\S]*?)<\/a>/gi)) {
    const title = decode(m[2]); const link = abs(m[1], pageUrl);
    if (title.length >= 12 && title.length <= 200 && link) out.push({ title, text: title, link });
  }
  return out;
}

/** The sector a draft is filed under: from the words where they name one, else from the deal type. */
export function sectorFor(category: OfferCategory, text: string): string {
  if (/\bsolar|renewable|wind\b/i.test(text)) return 'solar';
  if (/\b(ev|electric vehicle|charging)\b/i.test(text)) return 'ev';
  const byCat: Partial<Record<OfferCategory, string>> = { solar_epc: 'solar', manufacturing: 'manufacturing', oem_private_label: 'manufacturing', idle_capacity: 'manufacturing', warehouse_logistics: 'logistics',
    land_property: 'real_estate', construction: 'construction_epc', electrical: 'power_equipment', consulting: 'consulting', bpo_contract: 'employment', marketing_work: 'media' };
  return byCat[category] ?? 'trading';
}

/** Indian state names (and "Pan-India") for the place, when the words name one. */
const PLACES = ['Andhra Pradesh', 'Telangana', 'Karnataka', 'Tamil Nadu', 'Kerala', 'Maharashtra', 'Gujarat', 'Rajasthan', 'Madhya Pradesh', 'Uttar Pradesh', 'Bihar', 'West Bengal', 'Odisha', 'Punjab', 'Haryana', 'Delhi', 'Goa', 'Assam', 'Jharkhand', 'Chhattisgarh', 'Uttarakhand', 'Himachal Pradesh'];
const placeOf = (text: string) => PLACES.find((p) => new RegExp(`\\b${p}\\b`, 'i').test(text)) ?? (/\b(pan[- ]india|all india)\b/i.test(text) ? 'Pan-India' : null);

/** Rule-based drafts from a page. Duplicate links are dropped. */
export function draftsFrom(body: string, pageUrl: string, max = 25): DealDraft[] {
  const seen = new Set<string>(); const out: DealDraft[] = [];
  for (const c of candidates(body, pageUrl)) {
    const category = classifyDeal(c.text);
    if (!category || seen.has(c.link)) continue;
    seen.add(c.link);
    const summary = c.text.length > c.title.length + 10 ? c.text.slice(c.title.length).trim().slice(0, 600) : `${LABEL.get(category)} found on a public page. Open the source for the full details.`;
    out.push({ title: c.title.slice(0, 160), summary, link: c.link, category, sector: sectorFor(category, c.text), city: null, region: placeOf(c.text) });
    if (out.length >= max) break;
  }
  return out;
}

/** With a language model configured: a cleaner title and summary from the same words. Falls back to the rule draft. */
export async function tidy(d: DealDraft): Promise<DealDraft> {
  if (!llmAvailable()) return d;
  try {
    const r = await llmText({ maxTokens: 300, timeoutMs: 45_000, json: true,
      system: 'You tidy business-deal listings for a B2B network. Use only facts in the text. Never add numbers, names or places that are not in it. Reply with JSON only: {"title": string (max 90 chars), "summary": string (max 300 chars), "city": string|null}.',
      user: `Category: ${LABEL.get(d.category)}\nTitle: ${d.title}\nText: ${d.summary}` });
    const j = llmJson(r.text) as { title?: unknown; summary?: unknown; city?: unknown };
    return { ...d, title: typeof j.title === 'string' && j.title.trim() ? j.title.trim().slice(0, 160) : d.title,
      summary: typeof j.summary === 'string' && j.summary.trim() ? j.summary.trim().slice(0, 600) : d.summary,
      city: typeof j.city === 'string' && j.city.trim() && d.summary.toLowerCase().includes(j.city.trim().toLowerCase()) ? j.city.trim() : null };
  } catch { return d; }
}

/** Reads the page once (after robots.txt). Throws with a plain reason when it cannot. */
export async function readPage(url: string): Promise<string> {
  const u = new URL(url);
  if (u.protocol !== 'https:' && u.protocol !== 'http:') throw new Error('Only web pages (http or https) can be read');
  const robots = await fetch(`${u.origin}/robots.txt`, { headers: { 'user-agent': DEAL_AGENT_UA } }).then((r) => (r.ok ? r.text() : '')).catch(() => '');
  if (robots && !robotsAllows(robots, u.pathname + u.search, 'COLLABIZ-DealAgent')) throw new Error('The site’s robots.txt does not allow reading this page');
  const res = await fetch(url, { headers: { 'user-agent': DEAL_AGENT_UA, accept: 'application/rss+xml, application/atom+xml, text/html;q=0.9, */*;q=0.5' }, signal: AbortSignal.timeout(30_000) });
  if (!res.ok) throw new Error(`The page answered ${res.status}`);
  return (await res.text()).slice(0, 2_000_000);
}
