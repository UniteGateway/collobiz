/**
 * Readers for the approved public sources. Each turns a page into opportunity items with the source link; nothing is
 * invented — fields the page does not show stay empty. Classification is keyword-based and explainable.
 */
import { createHash } from 'node:crypto';
import { countryCode, guessSector, OPS_STATES } from '@collabiz/types';

export interface FeedItem {
  externalId: string; kind: 'tender' | 'scheme' | 'scheme_update' | 'award' | 'project'; title: string; summary: string | null; organisation: string | null; refNo: string | null;
  url: string; publishedOn: string | null; closesOn: string | null;
  // Optional BIE fields — only what the source publishes.
  country?: string | null; city?: string | null; valueAmount?: number | null; valueCurrency?: string | null; quantity?: string | null; eligibility?: string | null;
  contactName?: string | null; contactEmail?: string | null; contactPhone?: string | null; documents?: { label: string; url: string }[];
  /** Hints from structured source fields (e.g. World Bank procurement group, TED CPV codes). */
  typesHint?: string[]; categoriesHint?: string[]; solarHint?: boolean;
  /** Original-language description from the source (not stored); used only to write an optional English AI summary. */
  sourceText?: string | null; sourceLang?: string | null;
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
export function classify(i: Pick<FeedItem, 'title' | 'summary' | 'kind'> & Partial<Pick<FeedItem, 'typesHint' | 'categoriesHint' | 'solarHint' | 'country'>>) {
  const t = `${i.title} ${i.summary ?? ''}`;
  const solar = !!i.solarHint || /\b(solar|pv|photovoltaic|rooftop|bess|battery|storage|wind|hybrid|renewable|green hydrogen|re power|ists)\b/i.test(t);
  const sector = solar ? 'solar' : guessSector(t);
  const work = i.kind === 'tender' || i.kind === 'award' || i.kind === 'project';
  const goals = new Set<string>(work ? ['tenders_epc', 'find_customers'] : ['discounted_power', 'energy_benefits']);
  const types = new Set<string>(work ? (i.typesHint?.length ? i.typesHint : ['contractor_epc']) : ['land_roof_owner', 'retail_store', 'office_bpo']);
  // Supply work suits manufacturers and traders (title only — summaries mention "procurement" everywhere).
  const supply = /\b(supply|purchase|procurement of (goods|equipment|materials?)|equipment|modules?|inverters?|cables?|structures?)\b/i.test(i.title) || !!i.typesHint?.includes('manufacturer');
  if (supply) { goals.add('sell_products'); types.add('manufacturer'); types.add('trader_exporter'); }
  if (/\b(consultan\w*|pmc|survey|study|advisory|audit)\b/i.test(t)) { types.add('consultant'); goals.add('project_team'); }
  if (/\b(trading of (renewable )?power|power purchase|ppa)\b/i.test(t)) goals.add('discounted_power');
  const india = !i.country || i.country === 'IND';
  const state = india ? (OPS_STATES as readonly (readonly [string, string])[]).find(([, n]) => new RegExp(`\\b${n}\\b`, 'i').test(t))?.[0]
    ?? CITIES.find(([re]) => re.test(t))?.[1] ?? null : null;
  // Categories: what kind of opportunity this is (an item can be several).
  const cats = new Set<string>(i.categoriesHint ?? []);
  if (i.kind === 'tender') cats.add('tender');
  if (i.kind === 'award') { cats.add('subcontracting'); goals.add('project_team'); }
  if (i.kind === 'project') { goals.add('investment_jv'); goals.add('project_team'); }
  if (solar) cats.add('energy');
  if (/\b(joint venture|consortium|partnership|alliance)\b/i.test(t)) cats.add('collaboration');
  if (/\b(investors?|equity|private placement|fund ?raising)\b/i.test(t)) cats.add('investment');
  if (/\b(export|import|international buyer)\b/i.test(t)) cats.add('trade');
  if ((supply && i.kind !== 'award') || /\b(manufactur\w*|oem|contract manufacturing|private label)\b/i.test(t)) cats.add('manufacturing');
  if (/\b(franchise|dealership|distributorship|distributors?)\b/i.test(t)) cats.add('franchise');
  if (/\b(exhibition|expo|trade fair|summit|buyer[- ]seller meet)\b/i.test(t)) cats.add('event');
  if (/\b(sale of (the )?(company|business|plant|factory|assets)|insolvency|liquidation|e-?auction of assets)\b/i.test(t)) cats.add('acquisition');
  return { sector, goals: [...goals], businessTypes: [...types], state, categories: [...cats] };
}

const WB_TYPES: Record<string, string[]> = { CW: ['contractor_epc'], GO: ['manufacturer', 'trader_exporter'], CS: ['consultant'], NC: ['contractor_epc', 'service_provider'] };
const WB_OPEN = /invitation for bids|request for expression of interest|prequalification|request for proposals|general procurement notice|specific procurement notice/i;
const clip = (s: string | null | undefined, n: number) => { const v = (s ?? '').trim(); return v ? (v.length > n ? `${v.slice(0, n - 1).trimEnd()}…` : v) : null; };

/**
 * World Bank procurement notices API (documented public API: search.worldbank.org/api/v2/procnotices). Keeps open
 * invitations (bids, expressions of interest, prequalification) and recent contract awards (possible subcontracting).
 * The contact is the official one the World Bank publishes with the notice.
 */
export function parseWorldBank(json: string, today = new Date().toISOString().slice(0, 10)): FeedItem[] {
  let d: { procnotices?: Record<string, string>[] };
  try { d = JSON.parse(json); } catch { throw new Error('World Bank answer was not JSON'); }
  if (!Array.isArray(d.procnotices)) throw new Error('World Bank answer had no procurement notices — the API may have changed');
  const out: FeedItem[] = [];
  for (const n of d.procnotices) {
    const type = n.notice_type ?? '';
    const award = /contract award/i.test(type);
    if (!award && !WB_OPEN.test(type)) continue;
    if (award && !['CW', 'GO'].includes(n.procurement_group ?? '')) continue; // awards for works and goods can need subcontractors and suppliers
    const closesOn = award ? null : isoDate(n.submission_deadline_date);
    if (closesOn && closesOn < today) continue;
    const desc = text(n.bid_description ?? '') || text(n.project_name ?? '');
    if (!n.id || !desc) continue;
    const body = text(n.notice_text ?? '');
    out.push({
      externalId: n.id, kind: award ? 'award' : 'tender',
      title: clip(award ? `Contract awarded: ${desc}` : desc, 300)!,
      summary: clip([`${type} · ${n.procurement_method_name ?? ''}`.replace(/ · $/, ''), n.project_name ? `World Bank project: ${n.project_name} (${n.project_id})` : null, body ? clip(body, 400) : null].filter(Boolean).join('. '), 1200),
      organisation: clip(n.contact_organization, 200) ?? (n.project_ctry_name ? `World Bank-financed project in ${n.project_ctry_name}` : null),
      refNo: clip(n.bid_reference_no, 120), url: `https://projects.worldbank.org/en/projects-operations/procurement-detail/${encodeURIComponent(n.id)}`,
      publishedOn: isoDate(n.noticedate), closesOn,
      country: countryCode(n.project_ctry_name), city: null, valueAmount: null, valueCurrency: null, quantity: null, eligibility: null,
      contactName: clip(n.contact_name, 120), contactEmail: clip(n.contact_email, 160), contactPhone: clip(n.contact_phone_no, 60),
      documents: [], typesHint: WB_TYPES[n.procurement_group ?? ''] ?? undefined,
    });
  }
  return out;
}

/** TED CPV codes we treat as energy (solar, PV, wind, batteries, power plants, electricity). */
export const TED_ENERGY_CPV = ['09330000', '09331000', '09331100', '09331200', '09332000', '31712331', '45261215', '09310000', '31121000', '31121300', '31440000', '31682000', '45251100', '45251160', '45315000', '65300000', '71314000'];
const first = <T,>(v: T[] | T | undefined | null): T | null => (Array.isArray(v) ? v[0] ?? null : v ?? null);
const anyLang = (m: Record<string, string | string[]> | undefined) => { if (!m) return null; const v = m.eng ?? m.ENG ?? Object.values(m)[0]; return first(v as string[] | string) ?? null; };

/**
 * TED (Tenders Electronic Daily, the EU's official journal of public contracts) search API v3: contract notices for
 * energy CPV codes. Value is the sum of lot estimates when the buyer published them in one currency.
 */
export function parseTed(json: string, today = new Date().toISOString().slice(0, 10)): FeedItem[] {
  let d: { notices?: Record<string, unknown>[] };
  try { d = JSON.parse(json); } catch { throw new Error('TED answer was not JSON'); }
  if (!Array.isArray(d.notices)) throw new Error('TED answer had no notices — the API may have changed');
  const out: FeedItem[] = [];
  for (const n of d.notices as Record<string, any>[]) {
    const id = n['publication-number'] as string | undefined;
    const title = anyLang(n['notice-title']);
    if (!id || !title) continue;
    const closesOn = isoDate(first(n['deadline-receipt-tender-date-lot']));
    if (closesOn && closesOn < today) continue;
    const vals = ((n['estimated-value-lot'] as string[] | undefined) ?? []).map(Number).filter((x) => x > 0);
    const curs = [...new Set((n['estimated-value-cur-lot'] as string[] | undefined) ?? [])];
    const links = n.links ?? {};
    const html = links.html?.ENG ?? first(Object.values(links.html ?? {}) as string[]) ?? `https://ted.europa.eu/en/notice/-/detail/${id}`;
    const pdf = links.pdf?.ENG;
    const cpv = [...new Set((n['classification-cpv'] as string[] | undefined) ?? [])];
    const descMap = (n['description-lot'] ?? {}) as Record<string, string[]>;
    const descLang = Object.keys(descMap)[0] ?? null;
    const sourceText = descLang ? clip([...new Set(descMap[descLang])].join('\n'), 4000) : null;
    out.push({
      externalId: id, kind: 'tender', title: clip(title, 300)!, summary: cpv.length ? `CPV ${cpv.slice(0, 6).join(', ')}. Full notice in the original language on TED.` : null,
      organisation: clip(anyLang(n['buyer-name']), 200), refNo: id, url: html,
      publishedOn: isoDate(n['publication-date']), closesOn,
      country: first(n['buyer-country']) ?? null, city: null,
      valueAmount: vals.length && curs.length === 1 ? vals.reduce((a, b) => a + b, 0) : null, valueCurrency: vals.length && curs.length === 1 ? curs[0] : null,
      quantity: null, eligibility: null, contactName: null, contactEmail: null, contactPhone: null,
      documents: pdf ? [{ label: 'Notice (PDF)', url: pdf }] : [],
      solarHint: cpv.some((c) => TED_ENERGY_CPV.includes(c)), sourceText, sourceLang: descLang,
      // Works → EPC contractors; engineering → consultants; electricity supply → power traders; equipment → manufacturers.
      typesHint: cpv.some((c) => c.startsWith('45')) ? ['contractor_epc'] : cpv.some((c) => c.startsWith('71')) ? ['consultant']
        : cpv.every((c) => c.startsWith('0931') || c.startsWith('653') || c.startsWith('091')) ? ['trader_exporter'] : ['manufacturer', 'trader_exporter', 'contractor_epc'],
    });
  }
  return out;
}

/**
 * Asian Development Bank "proposed projects" RSS (www.adb.org/rss/proposed-projects): the bank's pipeline of projects
 * being prepared for financing — early notice for EPC firms, suppliers, consultants and co-financiers. The feed gives
 * title, link and description only; country, value and dates are left empty rather than guessed.
 */
export function parseAdbProjects(xml: string): FeedItem[] {
  if (!/<rss\b|<channel\b/i.test(xml)) throw new Error('ADB answer was not an RSS feed');
  const out: FeedItem[] = [];
  for (const m of xml.matchAll(/<item>([\s\S]*?)<\/item>/gi)) {
    const tag = (t: string) => { const v = m[1].match(new RegExp(`<${t}>([\\s\\S]*?)<\\/${t}>`, 'i'))?.[1] ?? ''; return text(v.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')); };
    const title = tag('title'); const link = tag('link');
    const projectNo = link.match(/\/projects\/([\w-]+)\//)?.[1];
    if (!title || !link.startsWith('https://www.adb.org/') || !projectNo) continue;
    out.push({ externalId: projectNo, kind: 'project', title: clip(title, 300)!, summary: clip(tag('description'), 1200), organisation: 'Asian Development Bank (proposed financing)',
      refNo: `ADB ${projectNo}`, url: link, publishedOn: null, closesOn: null, country: null, documents: [],
      categoriesHint: ['investment', 'collaboration'], typesHint: ['contractor_epc', 'consultant', 'manufacturer', 'investor'] });
  }
  if (!out.length) throw new Error('No projects found in the ADB feed — the feed may have changed');
  return out;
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
