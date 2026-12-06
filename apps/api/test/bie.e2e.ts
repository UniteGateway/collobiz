/**
 * COLLABIZ Business Intelligence Engine: World Bank and TED readers (real saved API answers), categories, quality
 * score, "Not disclosed" values, member home feed ranked by fit, agent coverage and the 08:00 IST digest.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import type { INestApplication } from '@nestjs/common';
import { qualityScore, matchOpportunity, bieValue, countryFlag } from '@collabiz/types';
import { resetConfigForTests } from '../src/config';
import { parseTed, parseWorldBank } from '../src/modules/web-feed/parsers';
import { WebFeedService } from '../src/modules/web-feed/web-feed.controller';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';
import { Pool } from 'pg';

process.env.WEB_FEED_FIXTURE_DIR = join(__dirname, 'fixtures/web-feed');
resetConfigForTests();
const fx = (f: string) => readFileSync(join(__dirname, 'fixtures/web-feed', f), 'utf8');

describe('Business Intelligence Engine', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));
  const sql = async (q: string, v: unknown[] = []) => { const p = new Pool({ connectionString: process.env.DATABASE_URL }); try { return (await p.query(q, v)).rows; } finally { await p.end(); } };

  it('World Bank reader: open invitations and works/goods awards; closed bids dropped; official contact kept; nothing invented', () => {
    const items = parseWorldBank(fx('worldbank.json'), '2026-11-29');
    expect(items.map((i) => i.externalId)).toEqual(['OP00484382', 'OP00484387', 'OP00484368', 'OP00484385', 'OP00484378']); // OP00484376 closed on 28 Nov
    const award = items.find((i) => i.kind === 'award')!;
    expect(award.title).toMatch(/^Contract awarded: /);
    expect(award.country).toBe('IND');
    expect(items.every((i) => i.valueAmount === null)).toBe(true); // the API has no structured value: not guessed from text
    expect(items[0].url).toBe('https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00484382');
  });

  it('TED reader: English titles, lot values summed in one currency, past deadlines dropped', () => {
    const items = parseTed(fx('ted.json'), '2026-11-29');
    expect(items.map((i) => i.externalId)).toEqual(['810971-2026', '810991-2026', '811003-2026']); // 811100 closed on 27 Nov
    expect(items[1]).toMatchObject({ country: 'SVK', valueAmount: 820000, valueCurrency: 'EUR', closesOn: '2026-12-03' });
    expect(items[2].valueAmount).toBeNull();
    expect(items[0].documents?.[0].url).toMatch(/ted\.europa\.eu\/en\/notice\/810971-2026\/pdf/);
  });

  it('quality score, fit and values are explainable and never invent figures', () => {
    const q = qualityScore({ reliability: 'official_api', organisation: 'X', refNo: 'R1', publishedOn: '2026-11-28', closesOn: '2026-12-20', lastCheckedAt: null, country: 'IND', summary: 's', valueAmount: null, quantity: null, eligibility: null, documents: 1, contact: true }, new Date('2026-11-29'));
    expect(q.parts).toEqual({ source: 30, company: 25, freshness: 15, completeness: 15, clarity: 7 });
    expect(q.total).toBe(92);
    expect(bieValue(null, 'EUR')).toBe('Not disclosed');
    expect(bieValue(0, 'PLN')).toBe('Not disclosed');
    expect(bieValue(820000, 'EUR')).toBe('EUR 820,000');
    expect(countryFlag('IND')).toBe('🇮🇳');
    const m = matchOpportunity({ businessTypes: ['contractor_epc'], goals: ['tenders_epc'], sectors: ['solar'], state: 'TG' }, { businessTypes: ['contractor_epc'], goals: ['tenders_epc'], sector: 'solar', state: 'TG', country: 'IND', categories: ['tender'] });
    expect(m).toMatchObject({ score: 100, label: 'Strong fit' });
  });

  it('runs both global sources into the review queue with categories, country and quality; members see approved items in Today', async () => {
    const o = (await get('/admin/web-feed', t.uniteAdmin).expect(200)).body;
    expect(o.sources.map((s: any) => s.code)).toEqual(expect.arrayContaining(['worldbank', 'ted']));
    expect(o.sources.find((s: any) => s.code === 'ted')).toMatchObject({ reliability: 'official_api', region: 'Europe', agent: 'energy' });
    expect(o.agents).toHaveLength(12);
    expect(o.agents.find((a: any) => a.code === 'acquisition')).toMatchObject({ active: false, note: 'No approved source yet' });
    expect(o.agents.find((a: any) => a.code === 'energy').active).toBe(true);

    const wb = (await post('/admin/web-feed/sources/worldbank/run', t.uniteAdmin).expect(200)).body;
    const ted = (await post('/admin/web-feed/sources/ted/run', t.uniteAdmin).expect(200)).body;
    expect(wb.status).toBe('ok'); expect(ted.status).toBe('ok');
    expect(wb.found).toBeGreaterThanOrEqual(1); expect(ted.found).toBeGreaterThanOrEqual(1);

    const pending = (await get('/admin/web-feed/items?status=pending&source=ted', t.uniteAdmin).expect(200)).body;
    const svk = pending.find((i: any) => i.country === 'SVK');
    expect(svk).toMatchObject({ value: 'EUR 820,000', quantity: 'Not disclosed', eligibility: 'Not disclosed', verification: 'source_checked' });
    expect(svk.categories).toEqual(expect.arrayContaining(['tender', 'energy']));
    expect(svk.quality).toBeGreaterThan(50);
    const wbItems = (await get('/admin/web-feed/items?status=pending&source=worldbank', t.uniteAdmin).expect(200)).body;
    expect(wbItems.find((i: any) => i.kind === 'award').categories).toContain('subcontracting');
    expect((await get('/admin/web-feed/items?status=pending&category=subcontracting', t.uniteAdmin).expect(200)).body.every((i: any) => i.categories.includes('subcontracting'))).toBe(true);

    // Nothing is visible until approved.
    const before = (await get('/bie/today', t.ravi).expect(200)).body;
    expect(before.items.filter((i: any) => ['ted', 'worldbank'].includes(i.sourceCode))).toHaveLength(0);
    await post('/admin/web-feed/items/review', t.uniteAdmin, { ids: [...pending, ...wbItems].map((i: any) => i.id), decision: 'approve' }).expect(200);
    // Today shows only notices still open on the real calendar; keep the saved pages' deadlines in the future so this does not depend on the test date.
    await sql(`update web_items set closes_on = to_char(current_date + 30, 'YYYY-MM-DD') where closes_on is not null and closes_on < to_char(current_date, 'YYYY-MM-DD')`);
    const today = (await get('/bie/today', t.ravi).expect(200)).body;
    expect(today.items.length).toBeGreaterThanOrEqual(pending.length);
    expect(today.categories.find((c: any) => c.code === 'energy').count).toBeGreaterThan(0);
    expect(today.countries.map((c: any) => c.code)).toEqual(expect.arrayContaining(['SVK', 'IND']));
    expect((await get('/bie/today?category=subcontracting', t.ravi).expect(200)).body.items.every((i: any) => i.categories.includes('subcontracting'))).toBe(true);
    expect((await get('/bie/today?country=SVK', t.ravi).expect(200)).body.items.every((i: any) => i.country === 'SVK')).toBe(true);
    expect((await get('/public-notices?category=energy&sort=quality', t.ravi).expect(200)).body.length).toBeGreaterThan(0);
  });

  it('personalised ranking and the 08:00 IST digest (once per member per day)', async () => {
    // Ravi's organisation tells the Finder it is an EPC contractor looking for tenders.
    await post('/collab/intents', t.ravi, { businessTypes: ['contractor_epc'], goals: ['tenders_epc'], resources: ['technical'] }).expect(201);
    const today = (await get('/bie/today', t.ravi).expect(200)).body;
    expect(today.personalised).toBe(true);
    expect(today.items[0].match.label).toMatch(/fit/);
    expect(today.items[0].match.reasons).toContain('Suits your type of business');

    const feed = app.get(WebFeedService);
    const at8 = new Date('2026-11-30T02:40:00Z'); // 08:10 IST
    const ravi = (await sql(`select user_id from collab_intents order by created_at desc limit 1`))[0].user_id;
    await sql(`update web_items set reviewed_at = $1 where status = 'approved'`, [new Date(at8.getTime() - 3600_000)]);
    const r1 = await feed.digest(at8);
    expect(r1.sent).toBeGreaterThanOrEqual(1);
    expect((await feed.digest(at8)).sent).toBe(0); // idempotent
    const n = await sql(`select title, link from notifications where user_id = $1 and link = '/discover'`, [ravi]);
    expect(n).toHaveLength(1);
    expect(n[0].title).toMatch(/new opportunit(y fits|ies fit) your business/);
    await post('/admin/bie/digest', t.ravi).expect(403);
  });

  it('ADB proposed projects feed the Investment agent; member posts and Unite offers appear in Today with platform links', async () => {
    const r = (await post('/admin/web-feed/sources/adb_projects/run', t.uniteAdmin).expect(200)).body;
    expect(r).toMatchObject({ status: 'ok', found: 4, added: 4 });
    const items = (await get('/admin/web-feed/items?status=pending&source=adb_projects', t.uniteAdmin).expect(200)).body;
    expect(items[0]).toMatchObject({ kind: 'project', country: null, value: 'Not disclosed' });
    expect(items[0].categories).toEqual(expect.arrayContaining(['investment', 'collaboration']));
    expect(items[0].url).toMatch(/^https:\/\/www\.adb\.org\/projects\//);
    await post('/admin/web-feed/items/review', t.uniteAdmin, { ids: items.map((i: any) => i.id), decision: 'approve' }).expect(200);
    const o = (await get('/admin/web-feed', t.uniteAdmin).expect(200)).body;
    expect(o.agents.find((a: any) => a.code === 'investment')).toMatchObject({ active: true });
    expect(o.agents.find((a: any) => a.code === 'commission').note).toMatch(/Unite offers/);
    const today = (await get('/bie/today', t.asha).expect(200)).body;
    const posts = today.items.filter((i: any) => i.sourceCode === 'collabiz');
    expect(posts.length).toBeGreaterThan(0); // seeded marketplace opportunities the member may see
    expect(posts.every((p: any) => p.url.startsWith('/opportunities/') || p.url.startsWith('/offers/'))).toBe(true);
    expect(today.items.some((i: any) => i.sourceCode === 'adb_projects')).toBe(true);
    expect((await get('/bie/today?category=investment', t.asha).expect(200)).body.items.every((i: any) => i.categories.includes('investment'))).toBe(true);
    await sql(`update web_items set last_seen_at = now() - interval '15 days' where source_code = 'adb_projects'`);
    expect((await app.get(WebFeedService).expireDue('adb_projects')).length).toBe(4); // no longer listed by ADB for 14 days
  });

  it('daily schedule uses each source’s own IST time; deadline check expires closed items', async () => {
    const feed = app.get(WebFeedService);
    await sql(`update web_sources set last_run_at = null`);
    const early = await feed.daily(new Date('2026-12-01T19:10:00Z')); // 00:40 IST: only World Bank (00:30) is due
    expect(early.map((r) => r.source)).toEqual(['worldbank']);
    await sql(`update web_sources set last_run_at = '2026-12-01T19:10:00Z' where code = 'worldbank'`); // the run happened "then"
    const later = await feed.daily(new Date('2026-12-02T01:30:00Z')); // 07:00 IST same day: the rest are due
    expect(later.map((r) => r.source).sort()).toEqual(['adb_projects', 'cppp', 'pm_surya_ghar', 'seci', 'ted']);
    const [it] = await sql(`select id from web_items where source_code = 'ted' and status = 'approved' limit 1`);
    await sql(`update web_items set closes_on = '2020-01-01' where id = $1`, [it.id]);
    const exp = await feed.expireDue();
    expect(exp.map((x) => x.id)).toContain(it.id);
  });
});
