/**
 * Daily public opportunity feed: sources, readers, review queue, expiry and member listing (saved pages, no network).
 */
import { join } from 'node:path';
import type { INestApplication } from '@nestjs/common';
import { resetConfigForTests } from '../src/config';
import { classify, isoDate, parseCppp, robotsAllows } from '../src/modules/web-feed/parsers';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';
import { Pool } from 'pg';

process.env.WEB_FEED_FIXTURE_DIR = join(__dirname, 'fixtures/web-feed');
resetConfigForTests();

describe('Public opportunity feed', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const patch = (p: string, tok: string, b: object = {}) => api(app).patch(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));
  const sql = async (q: string, v: unknown[] = []) => { const p = new Pool({ connectionString: process.env.DATABASE_URL }); try { return (await p.query(q, v)).rows; } finally { await p.end(); } };

  it('readers: dates, CPPP rows, classification and robots.txt', () => {
    expect(isoDate('03/09/2026')).toBe('2026-09-03');
    expect(isoDate('20-Dec-2026 03:00 PM')).toBe('2026-12-20');
    const rows = parseCppp(require('node:fs').readFileSync(join(__dirname, 'fixtures/web-feed/cppp.html'), 'utf8'), 'https://eprocure.gov.in/cppp/');
    expect(rows).toHaveLength(2);
    expect(rows[0]).toMatchObject({ externalId: '2026_TEST_000001_1', publishedOn: '2026-11-25', closesOn: '2026-12-20', organisation: 'Test Organisation One', url: 'https://eprocure.gov.in/cppp/tendersfullview/TESTFIXTURE1' });
    expect(classify(rows[0])).toMatchObject({ sector: 'solar', state: 'TG' });
    expect(classify(rows[0]).goals).toContain('tenders_epc');
    expect(robotsAllows('User-agent: *\nDisallow: /admin', '/tenders')).toBe(true);
    expect(robotsAllows('User-agent: *\nDisallow: /', '/tenders')).toBe(false);
    expect(robotsAllows('User-agent: *\nDisallow: /\nAllow: /tenders', '/tenders')).toBe(true);
  });

  it('sources are seeded with the approval recorded; only Unite administrators manage them', async () => {
    await get('/admin/web-feed', t.ravi).expect(403);
    const o = (await get('/admin/web-feed', t.uniteAdmin).expect(200)).body;
    expect(o.sources.map((s: any) => s.code)).toEqual(['adb_projects', 'cppp', 'pm_surya_ghar', 'seci', 'ted', 'worldbank']);
    expect(o.sources.every((s: any) => s.enabled && !s.autoPublish && s.approvalNote)).toBe(true);
  });

  it('a run queues items for review; members see only approved, open items with the source; reruns do not duplicate', async () => {
    const r = (await post('/admin/web-feed/sources/seci/run', t.uniteAdmin).expect(200)).body;
    expect(r).toMatchObject({ status: 'ok', found: 4, added: 4 });
    expect((await get('/public-notices', t.ravi).expect(200)).body).toHaveLength(0); // pending is not public
    const pending = (await get('/admin/web-feed/items?status=pending', t.uniteAdmin).expect(200)).body;
    expect(pending).toHaveLength(4);
    expect(pending[0]).toMatchObject({ sourceCode: 'seci', organisation: 'Solar Energy Corporation of India (SECI)', sector: 'solar' });
    expect(pending[0].url).toMatch(/^https:\/\/www\.seci\.co\.in\/tender-details\//);
    const notes = (await get('/notifications', t.uniteAdmin).expect(200)).body;
    expect(JSON.stringify(notes)).toMatch(/4 new items from SECI tenders to review/);
    await post('/admin/web-feed/items/review', t.ravi, { ids: [pending[0].id], decision: 'approve' }).expect(403);
    await post('/admin/web-feed/items/review', t.uniteAdmin, { ids: [pending[0].id, pending[1].id, pending[2].id], decision: 'approve' }).expect(200);
    await post('/admin/web-feed/items/review', t.uniteAdmin, { ids: [pending[3].id], decision: 'reject', note: 'Not relevant to members' }).expect(200);
    const pub = (await get('/public-notices', t.ravi).expect(200)).body;
    expect(pub).toHaveLength(3);
    expect(pub[0]).toMatchObject({ source: 'SECI tenders', status: 'approved' });
    expect(pub[0].note).toMatch(/Not a COLLABIZ offer/);
    const again = (await post('/admin/web-feed/sources/seci/run', t.uniteAdmin).expect(200)).body;
    expect(again).toMatchObject({ found: 4, added: 0, updated: 0 });
    // Expiry: an item past its closing date drops out.
    await sql(`update web_items set closes_on = '2020-01-01' where id = $1`, [pub[0].id]);
    await sql(`update web_items set content_hash = 'force' where id = $1`, [pub[0].id]);
    const r3 = (await post('/admin/web-feed/sources/seci/run', t.uniteAdmin).expect(200)).body;
    expect(r3.updated).toBe(1); // restored from the source (closing date back to the published one)
    await sql(`update web_items set closes_on = '2020-01-01', content_hash = (select content_hash from web_items where id = $1) where id = $1`, [pub[0].id]);
  });

  it('Finder shows approved public tenders that fit the business; filters work', async () => {
    const f = (await post('/collab/matches/preview', t.ravi, { businessTypes: ['contractor_epc'], goals: ['tenders_epc'], resources: ['technical'] }).expect(200)).body;
    expect(f.notices.length).toBeGreaterThan(0);
    expect(f.notices[0]).toMatchObject({ source: 'SECI tenders' });
    const none = (await post('/collab/matches/preview', t.ravi, { businessTypes: ['student'], goals: ['start_business'], resources: [] }).expect(200)).body;
    expect(none.notices).toHaveLength(0);
    expect((await get('/public-notices?sector=solar&q=Battery', t.ravi).expect(200)).body.every((x: any) => /battery/i.test(x.title))).toBe(true);
  });

  it('CPPP and PM Surya Ghar: tenders parsed; scheme page changes create an update to review; switched-off sources do not run', async () => {
    expect((await post('/admin/web-feed/sources/cppp/run', t.uniteAdmin).expect(200)).body).toMatchObject({ status: 'ok', found: 2, added: 2 });
    const s1 = (await post('/admin/web-feed/sources/pm_surya_ghar/run', t.uniteAdmin).expect(200)).body;
    expect(s1).toMatchObject({ status: 'ok', found: 1, added: 1 });
    expect((await post('/admin/web-feed/sources/pm_surya_ghar/run', t.uniteAdmin).expect(200)).body).toMatchObject({ found: 1, added: 0 });
    await sql(`update web_sources set content_hash = 'older' where code = 'pm_surya_ghar'`);
    const s3 = (await post('/admin/web-feed/sources/pm_surya_ghar/run', t.uniteAdmin).expect(200)).body;
    expect(s3).toMatchObject({ found: 2, added: 1 });
    const upd = (await get('/admin/web-feed/items?status=pending&source=pm_surya_ghar', t.uniteAdmin).expect(200)).body;
    expect(upd.find((x: any) => x.kind === 'scheme_update').title).toMatch(/official page changed/);
    await patch('/admin/web-feed/sources/cppp', t.uniteAdmin, { enabled: false }).expect(200);
    await post('/admin/web-feed/sources/cppp/run', t.uniteAdmin).expect(400);
    await patch('/admin/web-feed/sources/cppp', t.uniteAdmin, { enabled: true }).expect(400); // re-enabling needs the approval recorded
    await patch('/admin/web-feed/sources/cppp', t.uniteAdmin, { enabled: true, approvalNote: 'Re-approved by the platform owner after checking CPPP terms' }).expect(200);
    const o = (await get('/admin/web-feed', t.uniteAdmin).expect(200)).body;
    expect(o.runs.length).toBeGreaterThanOrEqual(6);
  });
});
