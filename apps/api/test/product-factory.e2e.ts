/**
 * Unite Product Factory (Phase 1): starter catalogue, daily scan over approved feed items and open demand pools, evidence
 * and scoring, Ollama concept drafts (stand-in Ollama server — no GPU), staff moderation, member visibility and interest,
 * load/sun-hour source rules, sizing, hand-over to Venture AI and the once-a-day schedule. Synthetic notices only.
 */
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { resetConfigForTests } from '../src/config';
import { ProductFactoryService } from '../src/modules/product-factory/product-factory.controller';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

const calls: { model: string; messages: { role: string; content: string }[] }[] = [];
let down = false;
const fake: Server = createServer((req, res) => {
  let b = ''; req.on('data', (c) => (b += c));
  req.on('end', () => {
    if (down || req.url !== '/api/chat') { res.writeHead(down ? 503 : 404); res.end('{}'); return; }
    const j = JSON.parse(b); calls.push(j);
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ model: j.model, message: { role: 'assistant', content: 'Problem\nSchools in Dubai need drinking water.\n\nVerify\nThe tender scope.' }, done: true, prompt_eval_count: 90, eval_count: 40 }));
  });
});

describe('Unite Product Factory', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  const sql = async (q: string, v: unknown[] = []) => { const p = new Pool({ connectionString: process.env.DATABASE_URL }); try { return (await p.query(q, v)).rows; } finally { await p.end(); } };
  const req = (m: 'get' | 'post' | 'put' | 'patch', p: string, who: string, b?: object) => { const r = api(app)[m](`/v1${p}`).set(auth(who)); return b ? r.send(b) : r; };
  const today = new Date().toISOString().slice(0, 10);

  beforeAll(async () => {
    await new Promise<void>((r) => fake.listen(0, '127.0.0.1', r));
    Object.assign(process.env, { AI_PROVIDER: 'ollama', OLLAMA_URL: `http://127.0.0.1:${(fake.address() as AddressInfo).port}` });
    resetConfigForTests();
    await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app);
    await sql(`insert into web_sources (code, name, kind, url, homepage, enabled) values ('pf_test', 'Test source', 'tenders', 'https://example.org', 'https://example.org', true) on conflict do nothing`);
    const item = (ext: string, title: string, country: string | null, status = 'approved', published = today) =>
      sql(`insert into web_items (source_code, external_id, kind, title, url, status, country, published_on, content_hash) values ('pf_test', $1, 'tender', $2, $3, $4, $5, $6, $1)`, [ext, title, `https://example.org/notice/${ext}`, status, country, published]);
    await item('T1', 'Supply of atmospheric water generators for schools in Dubai', 'AE');
    await item('T2', 'Atmospheric water generator units, Sharjah municipality', 'AE');
    await item('T3', 'Belt conveyor replacement at coal handling plant, Telangana', 'IN');
    await item('T4', 'Atmospheric water generators — not yet approved', 'AE', 'pending');
    const [org] = await sql(`select o.id, m.user_id from organizations o join memberships m on m.organization_id = o.id join users u on u.id = m.user_id where u.email = 'asha@voltepc.example' limit 1`);
    await sql(`insert into demand_pools (code, org_id, title, spec, unit, state, target_qty, join_by, created_by, demo) values ('POOL-PF1', $1, 'Solar water pumps for farmers', '5 HP irrigation pump sets', 'units', 'Telangana', 200, $2, $3, false)`, [org.id, today, org.user_id]);
    await sql(`insert into demand_pools (code, org_id, title, spec, unit, state, target_qty, join_by, created_by, demo) values ('POOL-PF2', $1, 'Sample pump pool', 'irrigation pump', 'units', 'Telangana', 10, $2, $3, true)`, [org.id, today, org.user_id]);
  });
  afterAll(async () => {
    await app?.close(); fake.close();
    for (const k of ['AI_PROVIDER', 'OLLAMA_URL']) delete process.env[k];
    resetConfigForTests();
  });

  let awg: string;
  it('staff only: overview seeds the starter catalogue without invented loads or sun hours', async () => {
    await req('get', '/admin/product-factory', t.asha).expect(403);
    const o = (await req('get', '/admin/product-factory', t.uniteAdmin).expect(200)).body;
    expect(o.products.length).toBeGreaterThanOrEqual(10); expect(o.markets.length).toBeGreaterThanOrEqual(9);
    expect(o.products.every((p: { loadKw: number | null }) => p.loadKw === null)).toBe(true);
    expect(o.markets.every((m: { peakSunHours: number | null }) => m.peakSunHours === null)).toBe(true);
    expect(o).toMatchObject({ provider: 'ollama', settings: { autoScan: true, runAtIst: '07:00', autoDraftTop: 3, minEvidence: 1 } });
  });

  it('a load or sun-hour figure needs its source', async () => {
    const o = (await req('get', '/admin/product-factory', t.uniteAdmin).expect(200)).body;
    awg = o.products.find((p: { name: string }) => p.name === 'Atmospheric water generator').id;
    const bad = await req('patch', `/admin/product-factory/products/${awg}`, t.uniteAdmin, { loadKw: 1.2 }).expect(400);
    expect(bad.body.fields.hoursPerDay).toMatch(/both/);
    expect((await req('patch', `/admin/product-factory/products/${awg}`, t.uniteAdmin, { loadKw: 1.2, hoursPerDay: 10 }).expect(400)).body.fields.loadSource).toBeTruthy();
    await req('patch', `/admin/product-factory/products/${awg}`, t.uniteAdmin, { loadKw: 1.2, hoursPerDay: 10, loadSource: 'Test datasheet' }).expect(200);
    expect((await req('patch', '/admin/product-factory/markets/uae', t.uniteAdmin, { peakSunHours: 6 }).expect(400)).body.fields.sunSource).toBeTruthy();
    await req('patch', '/admin/product-factory/markets/uae', t.uniteAdmin, { peakSunHours: 6, sunSource: 'Test atlas' }).expect(200);
    await req('post', '/admin/product-factory/markets', t.uniteAdmin, { code: 'oman', name: 'Oman', country: 'om', keywords: ['oman', 'muscat'] }).expect(201);
  });

  it('scan keeps combinations with evidence, from approved items and real (non-sample) pools, and drafts the top ones with Ollama', async () => {
    const run = (await req('post', '/admin/product-factory/scan', t.uniteAdmin).expect(200)).body;
    expect(run).toMatchObject({ status: 'ok', trigger: 'manual', signals: 4 }); // 3 approved notices + 1 real pool
    expect(run.added).toBeGreaterThan(0); expect(run.drafted).toBe(3);
    expect(calls.length).toBe(3); expect(calls[0].model).toBe('qwen2.5:14b');
    expect(calls[0].messages[0].content).toMatch(/never invent suppliers/);

    const list = (await req('get', '/product-factory/ideas', t.uniteAdmin).expect(200)).body;
    const titles = list.ideas.map((i: { title: string }) => i.title);
    expect(titles).toContain('Solar + battery-powered atmospheric water generator — UAE (Dubai)');
    expect(titles).toContain('Solar-powered conveyor system — Telangana');
    expect(titles.some((x: string) => /water pump — Telangana/.test(x))).toBe(true);
    expect(list.ideas.every((i: { evidenceCount: number }) => i.evidenceCount >= 1)).toBe(true);
    // Sorted by score; the UAE water idea has two notices and leads its group.
    const uae = list.ideas.find((i: { title: string }) => i.title === 'Solar + battery-powered atmospheric water generator — UAE (Dubai)');
    expect(uae.evidenceCount).toBe(2);

    const d = (await req('get', `/product-factory/ideas/${uae.id}`, t.uniteAdmin).expect(200)).body;
    expect(d.evidence.map((e: { url: string }) => e.url).sort()).toEqual(['https://example.org/notice/T1', 'https://example.org/notice/T2']);
    expect(d.sizing).toMatchObject({ dailyKwh: 12, batteryKwh: 9 }); expect(d.sizing.pvKwp).toBeCloseTo(2.67, 2);
    expect(d.aiDraft).toMatch(/Schools in Dubai/); expect(d).toMatchObject({ aiProvider: 'ollama', aiModel: 'qwen2.5:14b' });

    // Re-running updates instead of duplicating, keeps drafts and drafts the next ideas in line.
    const again = (await req('post', '/admin/product-factory/scan', t.uniteAdmin).expect(200)).body;
    expect(again.added).toBe(0); expect(again.updated).toBe(run.added); expect(again.drafted).toBe(Math.min(3, run.added - 3));
    expect((await req('get', `/product-factory/ideas/${uae.id}`, t.uniteAdmin).expect(200)).body.aiDraft).toBe(d.aiDraft);
  });

  it('members see only published ideas; staff publish; members register interest once per role', async () => {
    const list = (await req('get', '/product-factory/ideas', t.uniteAdmin).expect(200)).body;
    const uae = list.ideas.find((i: { title: string; energy: string }) => /atmospheric water generator — UAE/.test(i.title) && i.energy === 'solar_battery');
    expect((await req('get', '/product-factory/ideas', t.asha).expect(200)).body.ideas).toHaveLength(0);
    await req('get', `/product-factory/ideas/${uae.id}`, t.asha).expect(404);
    await req('post', `/admin/product-factory/ideas/${uae.id}/status`, t.asha, { status: 'published' }).expect(403);
    await req('post', `/admin/product-factory/ideas/${uae.id}/status`, t.uniteAdmin, { status: 'published', note: 'Strong UAE signal' }).expect(200);
    const mine = (await req('get', '/product-factory/ideas', t.asha).expect(200)).body;
    expect(mine.ideas.map((i: { id: string }) => i.id)).toEqual([uae.id]);
    const d = (await req('get', `/product-factory/ideas/${uae.code}`, t.asha).expect(200)).body;
    expect(d.statusNote).toBeNull(); expect(d.interestList).toBeNull();
    await req('post', `/product-factory/ideas/${uae.id}/interest`, t.asha, { role: 'installer', note: 'We install solar in the UAE' }).expect(201);
    await req('post', `/product-factory/ideas/${uae.id}/interest`, t.asha, { role: 'installer' }).expect(400);
    await req('post', `/product-factory/ideas/${uae.id}/interest`, t.ravi, { role: 'distributor' }).expect(201);
    const staffView = (await req('get', `/product-factory/ideas/${uae.id}`, t.uniteAdmin).expect(200)).body;
    expect(staffView.interestsByRole).toEqual({ installer: 1, distributor: 1 }); expect(staffView.interestList).toHaveLength(2);
    expect((await req('get', `/product-factory/ideas/${uae.id}`, t.asha).expect(200)).body.mine).toHaveLength(1);
  });

  it('sends a published idea to Venture AI with its evidence, once', async () => {
    const list = (await req('get', '/product-factory/ideas?status=published', t.uniteAdmin).expect(200)).body;
    const id = list.ideas[0].id;
    const r = (await req('post', `/admin/product-factory/ideas/${id}/venture`, t.uniteAdmin).expect(201)).body;
    await req('post', `/admin/product-factory/ideas/${id}/venture`, t.uniteAdmin).expect(400);
    const [o] = await sql(`select type, origin, status, countries, concept from vai_opportunities where id = $1`, [r.opportunityId]);
    expect(o).toMatchObject({ type: 'combination', origin: 'combination', status: 'draft', countries: ['AE'] });
    const ev = await sql(`select kind, source from vai_evidence where opportunity_id = $1 order by source`, [r.opportunityId]);
    expect(ev).toEqual([{ kind: 'verified', source: 'https://example.org/notice/T1' }, { kind: 'verified', source: 'https://example.org/notice/T2' }]);
    // A new idea must be shortlisted first.
    const fresh = (await req('get', '/product-factory/ideas?status=new', t.uniteAdmin).expect(200)).body.ideas[0];
    await req('post', `/admin/product-factory/ideas/${fresh.id}/venture`, t.uniteAdmin).expect(400);
  });

  it('a draft request reports when Ollama is down; settings and the daily schedule run once a day', async () => {
    const id = (await req('get', '/product-factory/ideas?status=new', t.uniteAdmin).expect(200)).body.ideas[0].id;
    down = true;
    expect((await req('post', `/admin/product-factory/ideas/${id}/draft`, t.uniteAdmin).expect(400)).body.message).toMatch(/Ollama/);
    down = false;
    expect((await req('post', `/admin/product-factory/ideas/${id}/draft`, t.uniteAdmin).expect(200)).body).toMatchObject({ aiProvider: 'ollama' });

    await req('put', '/admin/product-factory/settings', t.uniteAdmin, { autoScan: true, runAtIst: '07:00', autoDraftTop: 0, minEvidence: 1 }).expect(200);
    const svc = app.get(ProductFactoryService);
    expect(await svc.tick(new Date('2026-12-06T01:00:00Z'))).toBeNull(); // 06:30 IST — before 07:00
    const first = await svc.tick(new Date('2026-12-06T02:00:00Z')); // 07:30 IST
    expect(first).toMatchObject({ trigger: 'schedule', status: 'ok', drafted: 0 });
    await sql(`update pf_runs set started_at = '2026-12-06T02:00:00Z' where id = $1`, [first!.id]);
    expect(await svc.tick(new Date('2026-12-06T10:00:00Z'))).toBeNull(); // same IST day
  });
});
