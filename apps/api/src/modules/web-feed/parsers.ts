/**
 * Readers for the approved public sources. Each turns a page into opportunity items with the source link; nothing is
 * invented — fields the page does not show stay empty. Classification is keyword-based and explainable.
 */
import { createHash } from 'node:crypto';
import { guessSector, OPS_STATES } from '@collabiz/types';

export interface FeedItem {
  externalId: string; kind: 'tender' | 'scheme' | 'scheme_update'; title: string; summary: string | null; organisation: string | null; refNo: string | null;
  url: string; publishedOn: string | null; closesOn: string | null;
}

const ENT: Record<string, string> = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ', '#39': "'" };
export const decode = (s: string) => s.replace(/&(#?\w+);/g, (m, e: string) => ENT[e] ?? (e.startsWith('#x') ? String.fromCharCode(parseInt(e.slice(2), 16)) : e.startsWith('#') ? String.fromCharCode(Number(e.slice(1))) : m));
export const text = (html: string) => decode(html.replace(/<!--[\s\S]*?-->/g, ' ').replace(/<[^>]+>/g, ' ')).replace(/\s+/g, ' ').trim();
const cells = (row: string) => [...row.replace(/<!--[\s\S]*?-->/g, '').matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map((m) => ({ raw: m[0], html: m[1], text: text(m[1]) }));
const MONTHS: Record<string, string> = { jan: '01', feb: '02', mar: '03', apr: '04', may: '05', jun: '06', jul: '07', aug: '08', sep: '09', oct: '10', nov: '11', dec: '12' };
/** dd/mm/yyyy, dd-mm-yyyy or dd-Mon-yyyy (any time part ignored) → yyyy-mm-dd. */
export function isoDate(s: string | null | undefined): string | null {
  if (!s) return null;
  let m = s.match(/(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})/);
  if (m) return `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}`;
  m = s.match(/(\d{1,2})[\s-]([A-Za-z]{3})[a-z]*[\s-](\d{4})/);
  if (m && MONTHS[m[2].toLowerCase()]) return `${m[3]}-${MONTHS[m[2].toLowerCase()]}-${m[1].padStart(2, '0')}`;
  m = s.match(/(\d{4})-(\d{2})-(\d{2})/);
  return m ? `${m[1]}-${m[2]}-${m[3]}` : null;
}
const abs = (href: string, base: string) => { try { return new URL(decode(href), base).toString(); } catch { return base; } };
export const hash = (s: string) => createHash('sha256').update(s).digest('hex');

/** SECI tenders page: table#tender-list rows (Tender ID, ETS ID, Ref No, Title, Publication date, Bid submission date, details link). */
export function parseSeci(html: string, base: string): FeedItem[] {
  const tbl = html.match(/<table[^>]*id="tender-list"[\s\S]*?<\/table>/i)?.[0];
  if (!tbl) throw new Error('SECI tender table not found — the page layout may have changed');
  const out: FeedItem[] = [];
  for (const row of tbl.split(/<tr\b/i).slice(1)) {
    const c = cells(row);
    if (c.length < 7) continue;
    const [, id, ets, ref, title, pub, bid, det] = c;
    if (!id.text || !title.text) continue;
    const order = (x: { raw: string; text: string }) => x.raw.match(/data-order="(\d{4}-\d{2}-\d{2})"/)?.[1] ?? isoDate(x.text);
    const href = det?.html.match(/href="([^"]+)"/)?.[1];
    out.push({ externalId: id.text, kind: 'tender', title: title.text, summary: ets.text ? `ETS tender ${ets.text}` : null, organisation: 'Solar Energy Corporation of India (SECI)',
      refNo: ref.text || null, url: href ? abs(href, base) : base, publishedOn: order(pub), closesOn: order(bid) });
  }
  return out;
}

/** CPPP "latest active tenders" listing: rows of e-Published date, closing date, opening date, title / ref / tender id, organisation. */
export function parseCppp(html: string, base: string): FeedItem[] {
  const out: FeedItem[] = [];
  for (const row of html.split(/<tr\b/i).slice(1)) {
    const c = cells(row);
    if (c.length < 6) continue;
    const dates = c.map((x) => isoDate(x.text));
    const tIdx = c.findIndex((x) => /<a\b/i.test(x.html) && x.text.length > 15);
    if (tIdx < 0 || !dates[1] || !dates[2]) continue;
    const a = c[tIdx].html.match(/<a\b[^>]*href="([^"]+)"[^>]*>([\s\S]*?)<\/a>/i);
    const title = text(a?.[2] ?? c[tIdx].html).replace(/^\[|\]$/g, '').trim();
    const rest = text(c[tIdx].html.replace(a?.[0] ?? '', ''));
    const tenderId = rest.match(/\b(\d{4}_[A-Z0-9]+_\d+_\d+)\b/)?.[1] ?? null;
    const ref = rest.replace(tenderId ?? '', '').split('/').map((x) => x.replace(/^\[|\]$/g, '').trim()).filter(Boolean).join('/') || null;
    if (!title) continue;
    out.push({ externalId: tenderId ?? hash(`${title}|${ref}|${dates[1]}`).slice(0, 24), kind: 'tender', title, summary: null, organisation: c[c.length - 1].text || null,
      refNo: ref, url: a ? abs(a[1], base) : base, publishedOn: dates[1], closesOn: dates[2] });
  }
  if (!out.length && !/latest active tenders|tender/i.test(html)) throw new Error('CPPP tender list not found — the page layout may have changed');
  return out;
}

/** PM Surya Ghar: the scheme itself (one item) plus a "page changed" item when the official page's text changes. */
export function parsePmSuryaGhar(html: string, url: string, previousHash: string | null): { items: FeedItem[]; contentHash: string } {
  const body = text(html.replace(/<script[\s\S]*?<\/script>|<style[\s\S]*?<\/style>/gi, ' '));
  const contentHash = hash(body);
  const title = text(html.match(/<meta[^>]+property="og:title"[^>]+content="([^"]+)"/i)?.[1] ?? html.match(/<title>([\s\S]*?)<\/title>/i)?.[1] ?? '') || 'PM Surya Ghar: Muft Bijli Yojana';
  const desc = text(html.match(/<meta[^>]+name="description"[^>]+content="([^"]+)"/i)?.[1] ?? '');
  const figures = [...new Set(body.match(/(?:₹|Rs\.?\s?|INR\s?)\s?[\d,]+(?:\s?(?:per|\/)\s?kW)?/gi) ?? [])].slice(0, 6);
  const items: FeedItem[] = [{ externalId: 'scheme', kind: 'scheme', title, summary: [desc, figures.length ? `Amounts on the official page: ${figures.join(', ')}.` : ''].filter(Boolean).join(' ') || null,
    organisation: 'Ministry of New and Renewable Energy (MNRE)', refNo: null, url, publishedOn: null, closesOn: null }];
  if (previousHash && previousHash !== contentHash) {
    items.push({ externalId: `update-${contentHash.slice(0, 16)}`, kind: 'scheme_update', title: `${title} — the official page changed`, summary: 'Check the subsidy amounts and rules on the official page; update the Unite Solar rate card if they changed.',
      organisation: 'Ministry of New and Renewable Energy (MNRE)', refNo: null, url, publishedOn: new Date().toISOString().slice(0, 10), closesOn: null });
  }
  return { items, contentHash };
}

const CITIES: [RegExp, string][] = [[/\bhyderabad|secunderabad|warangal\b/i, 'TG'], [/\bbengaluru|bangalore|mysuru|mysore\b/i, 'KA'], [/\bchennai|coimbatore|madurai\b/i, 'TN'], [/\bmumbai|pune|nagpur|nashik\b/i, 'MH'],
  [/\bnew delhi|delhi\b/i, 'DL'], [/\bahmedabad|surat|vadodara|rajkot|kutch\b/i, 'GJ'], [/\bkolkata\b/i, 'WB'], [/\bjaipur|jodhpur|bikaner\b/i, 'RJ'], [/\blucknow|kanpur|varanasi\b/i, 'UP'],
  [/\bbhopal|indore\b/i, 'MP'], [/\bvisakhapatnam|vijayawada|tirupati\b/i, 'AP'], [/\bkochi|thiruvananthapuram\b/i, 'KL'], [/\bbhubaneswar\b/i, 'OR'], [/\bpatna\b/i, 'BR'], [/\bchandigarh|ludhiana\b/i, 'PB']];

/** Sector, Finder goals and business types, and state from the title — explainable keyword rules. */
export function classify(i: Pick<FeedItem, 'title' | 'summary' | 'kind'>) {
  const t = `${i.title} ${i.summary ?? ''}`;
  const solar = /\b(solar|pv|photovoltaic|rooftop|bess|battery|storage|wind|hybrid|renewable|green hydrogen|re power|ists)\b/i.test(t);
  const sector = solar ? 'solar' : guessSector(t);
  const goals = new Set<string>(i.kind === 'tender' ? ['tenders_epc', 'find_customers'] : ['discounted_power', 'energy_benefits']);
  const types = new Set<string>(i.kind === 'tender' ? ['contractor_epc'] : ['land_roof_owner', 'retail_store', 'office_bpo']);
  if (/\b(supply|procurement|purchase|modules?|inverters?|cables?|structures?)\b/i.test(t)) { goals.add('sell_products'); types.add('manufacturer'); types.add('trader_exporter'); }
  if (/\b(consultan\w*|pmc|survey|study|advisory|audit)\b/i.test(t)) { types.add('consultant'); goals.add('project_team'); }
  if (/\b(trading of (renewable )?power|power purchase|ppa)\b/i.test(t)) goals.add('discounted_power');
  const state = (OPS_STATES as readonly (readonly [string, string])[]).find(([, n]) => new RegExp(`\\b${n}\\b`, 'i').test(t))?.[0]
    ?? CITIES.find(([re]) => re.test(t))?.[1] ?? null;
  return { sector, goals: [...goals], businessTypes: [...types], state };
}

/** Minimal robots.txt check for our user agent (and *): returns false when the path is disallowed. */
export function robotsAllows(robots: string, path: string, agent = 'collabiz') {
  let applies = false; let anyGroup = false; const dis: string[] = []; const allow: string[] = [];
  for (const raw of robots.split(/\r?\n/)) {
    const line = raw.replace(/#.*/, '').trim(); if (!line) continue;
    const [k, ...v] = line.split(':'); const key = k.trim().toLowerCase(); const val = v.join(':').trim();
    if (key === 'user-agent') { const ua = val.toLowerCase(); applies = ua === '*' || agent.toLowerCase().includes(ua); anyGroup = true; }
    else if (applies && key === 'disallow' && val) dis.push(val);
    else if (applies && key === 'allow' && val) allow.push(val);
  }
  if (!anyGroup) return true;
  const longest = (l: string[]) => Math.max(-1, ...l.filter((p) => path.startsWith(p)).map((p) => p.length));
  return longest(allow) >= longest(dis);
}
