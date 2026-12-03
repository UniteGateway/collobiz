/**
 * Unite Solar HT leads (confidential): grant + password locks, encrypted import, circles, segments, masked contacts,
 * visits, proposals, append-only access log, revoke and purge. Uses a synthetic file only — no real DISCOM data.
 */
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { DEFAULT_HT_SETTINGS, htSegment, satelliteLink, parseLatLng, maskTail } from '@collabiz/types';
import { api, auth, bootApp, loginAll, resetDatabase, seed, ACCOUNTS } from './helpers';

// Synthetic rows: invented names, example.com e-mails and 0000 phone numbers.
const CSV = [
  'SCNO,NAME,CAT,VOLTAGE,CMD,SERV_TYPE,INDUSTY_TYPE,ENERGY_SALES,DEMAND,ADDRESS,PHONENO,EMAILID,CIR_NAME,DIV_NAME,SEC_NAME',
  'TST-0001,Test Consumer Alpha,1,33,2500,NG,TEST MILLS,600000,1,1 Test Street,9000000001,alpha@example.com,TEST NORTH,DIV A,SEC A',
  'TST-0002,Test Consumer Beta,2,11,300,G,,20000,1,2 Test Street,9000000002,,TEST NORTH,DIV A,SEC B',
  'TST-0003,Test Consumer Gamma,1,11,400,NG,TEST FOODS,80000,1,3 Test Street,9000000003,gamma@example.com,TEST NORTH,DIV B,SEC C',
  'TST-0004,Test Consumer Delta,1,11,200,NG,TEST PRESS,15000,1,4 Test Street,9000000004,delta@example.com,TEST SOUTH,DIV C,SEC D',
  ',Missing Number,1,11,200,NG,,1,1,x,1,,TEST SOUTH,DIV C,SEC D',
].join('\n');

describe('Unite Solar HT leads', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  const tokens: Record<string, string> = {};
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const req = (m: 'get' | 'post' | 'put' | 'patch', p: string, who: string, b?: object) => {
    const r = api(app)[m](`/v1${p}`).set(auth(who));
    if (tokens[who]) r.set('x-ht-unlock', tokens[who]);
    return b ? r.send(b) : r;
  };
  const sql = async (q: string, v: unknown[] = []) => { const p = new Pool({ connectionString: process.env.DATABASE_URL }); try { return (await p.query(q, v)).rows; } finally { await p.end(); } };
  const unlock = async (who: string) => { tokens[who] = (await req('post', '/ht/unlock', who, { password: 'correct horse battery' }).expect(200)).body.token; };

  it('shared rules: segments, satellite link, coordinates and masking', () => {
    expect(htSegment({ cmdKva: 1500, monthlyKwh: 1, govt: false, category: 1 }, DEFAULT_HT_SETTINGS).segment).toBe('open_access');
    expect(htSegment({ cmdKva: 300, monthlyKwh: 1, govt: true, category: 2 }, DEFAULT_HT_SETTINGS).segment).toBe('leasing');
    expect(htSegment({ cmdKva: 400, monthlyKwh: 80000, govt: false, category: 1 }, DEFAULT_HT_SETTINGS).segment).toBe('leasing');
    expect(htSegment({ cmdKva: 200, monthlyKwh: 15000, govt: false, category: 1 }, DEFAULT_HT_SETTINGS).segment).toBe('rooftop_epc');
    expect(satelliteLink(17.385, 78.4867)).toMatch(/google\.com\/maps.*17\.385000,78\.486700.*satellite/);
    expect(parseLatLng('17.3850, 78.4867')).toEqual({ lat: 17.385, lng: 78.4867 });
    expect(maskTail('9000000001')).toMatch(/^•+001$/);
  });

  it('needs an administrator grant and the password; administrators set them up', async () => {
    expect((await req('get', '/ht/status', t.asha).expect(200)).body).toMatchObject({ access: false });
    await req('get', '/ht/consumers', t.asha).expect(403);
    await req('put', '/admin/ht/password', t.asha, { password: 'correct horse battery' }).expect(403);
    await req('put', '/admin/ht/password', t.uniteAdmin, { password: 'short' }).expect(400);
    await req('put', '/admin/ht/password', t.uniteAdmin, { password: 'correct horse battery' }).expect(200);
    await req('post', '/admin/ht/grants', t.uniteAdmin, { email: ACCOUNTS.asha, role: 'agent', circles: ['TEST NORTH'] }).expect(201);
    await req('post', '/admin/ht/grants', t.uniteAdmin, { email: ACCOUNTS.ravi, role: 'viewer', circles: [] }).expect(201);
    await req('post', '/admin/ht/grants', t.uniteAdmin, { email: 'nobody@example.com', role: 'viewer' }).expect(404);
    expect((await req('get', '/ht/status', t.asha).expect(200)).body).toMatchObject({ access: true, role: 'agent', circles: ['TEST NORTH'], passwordSet: true });
    // Granted but locked
    expect((await req('get', '/ht/consumers', t.asha).expect(423)).body.code).toBe('HT_LOCKED');
    await req('post', '/ht/unlock', t.asha, { password: 'wrong password!' }).expect(403);
    await unlock(t.asha);
    await req('get', '/ht/consumers', t.asha).expect(200);
  });

  it('imports the file encrypted, rejects rows without SCNO and updates on re-import', async () => {
    const up = () => { const r = api(app).post('/v1/admin/ht/import').set(auth(t.uniteAdmin)); if (tokens[t.uniteAdmin]) r.set('x-ht-unlock', tokens[t.uniteAdmin]); return r.attach('file', Buffer.from(CSV), { filename: 'ht-test.csv', contentType: 'text/csv' }); };
    await up().expect(423); // administrators need the password too
    await unlock(t.uniteAdmin);
    expect((await up().expect(201)).body).toMatchObject({ rows: 5, added: 4, updated: 0, rejected: 1 });
    expect((await up().expect(201)).body).toMatchObject({ added: 0, updated: 4 });
    const raw = await sql(`select name_enc, phone_enc, scno_hash from ht_consumers`);
    expect(raw).toHaveLength(4);
    expect(JSON.stringify(raw)).not.toMatch(/Test Consumer|9000000|TST-000/);
  });

  it('agents see only their circles, with segments; contacts are masked and revealed only with a reason and assignment', async () => {
    const l = (await req('get', '/ht/consumers', t.asha).expect(200)).body;
    expect(l.total).toBe(3);
    const sm = (await req('get', '/ht/summary', t.asha).expect(200)).body;
    expect(sm).toMatchObject({ total: 3, bySegment: { open_access: 1, leasing: 2 }, role: 'agent' });
    expect(sm.circles).toEqual([{ circle: 'TEST NORTH', count: 3 }]);
    const by = Object.fromEntries(l.items.map((i: any) => [i.name, i]));
    expect(by['Test Consumer Alpha'].segment).toBe('open_access');
    expect(by['Test Consumer Beta'].segment).toBe('leasing');
    expect(by['Test Consumer Gamma'].segment).toBe('leasing');
    expect(by['Test Consumer Delta']).toBeUndefined();
    expect((await req('get', '/ht/consumers?segment=open_access', t.asha).expect(200)).body.total).toBe(1);
    expect((await req('get', '/ht/consumers?scno=tst-0003', t.asha).expect(200)).body.items[0].name).toBe('Test Consumer Gamma');

    const gamma = by['Test Consumer Gamma'].id;
    const d = (await req('get', `/ht/consumers/${gamma}`, t.asha).expect(200)).body;
    expect(d.phoneMasked).toMatch(/^•+003$/);
    expect(d).toMatchObject({ scno: 'TST-0003', hasPhone: true, segment: 'leasing', existingSolar: 'unknown' });
    expect(JSON.stringify(d)).not.toMatch(/9000000003|gamma@example/);
    expect(d.estimate.monthlyKwh).toBe(80000);
    expect(d.estimate.kwp).toBeGreaterThan(0);

    const delta = (await sql(`select id from ht_consumers where circle = 'TEST SOUTH'`))[0].id;
    await req('get', `/ht/consumers/${delta}`, t.asha).expect(404); // other circle
    await req('post', `/ht/consumers/${gamma}/contact`, t.asha, { reason: 'Call to fix a visit' }).expect(403); // not assigned yet

    const when = new Date(Date.now() + 2 * 86400_000).toISOString();
    const v = (await req('post', `/ht/consumers/${gamma}/visits`, t.asha, { scheduledAt: when, notes: 'Roof survey' }).expect(201)).body;
    expect((await req('post', `/ht/consumers/${gamma}/contact`, t.asha, { reason: 'Call to fix a visit' }).expect(200)).body).toEqual({ phone: '9000000003', email: 'gamma@example.com' });
    expect((await req('get', '/ht/visits', t.asha).expect(200)).body.map((x: any) => x.name)).toContain('Test Consumer Gamma');

    await req('patch', `/ht/visits/${v.id}`, t.asha, { status: 'completed', existingSolar: 'rooftop', existingSolarKw: 50, roofAreaSqm: 3000, lat: 17.4, lng: 78.5, interest: 'high' }).expect(200);
    expect((await req('get', `/ht/consumers/${gamma}`, t.asha).expect(200)).body).toMatchObject({ status: 'visited', existingSolar: 'rooftop', existingSolarKw: 50, lat: 17.4, lng: 78.5 });
  });

  it('viewers can browse but not reveal or change', async () => {
    await unlock(t.ravi);
    const l = (await req('get', '/ht/consumers', t.ravi).expect(200)).body;
    expect(l.total).toBe(4);
    const id = l.items[0].id;
    await req('post', `/ht/consumers/${id}/contact`, t.ravi, { reason: 'just looking' }).expect(403);
    await req('patch', `/ht/consumers/${id}`, t.ravi, { status: 'lost' }).expect(403);
    await req('post', `/ht/consumers/${id}/proposals`, t.ravi, {}).expect(403);
  });

  it('auto proposal from the record; savings appear once the administrator sets the energy charge', async () => {
    const [delta] = await sql(`select id from ht_consumers where circle = 'TEST SOUTH'`);
    const p1 = (await req('post', `/ht/consumers/${delta.id}/proposals`, t.uniteAdmin, {}).expect(201)).body;
    expect(p1.segment).toBe('rooftop_epc');
    expect(p1.summary.capex).toBeGreaterThan(0);
    expect(p1.summary.year1Saving).toBeNull();
    expect(p1.summary.notes.join(' ')).toMatch(/energy charge/);
    await req('put', '/admin/ht/settings', t.uniteAdmin, { ...DEFAULT_HT_SETTINGS, tariffByCategory: { '1': 7.65 } }).expect(200);
    const p2 = (await req('post', `/ht/consumers/${delta.id}/proposals`, t.uniteAdmin, {}).expect(201)).body;
    expect(p2.summary.year1Saving).toBeGreaterThan(0);
    expect(p2.summary.simplePaybackYears).toBeGreaterThan(0);
    const view = (await req('get', `/ht/proposals/${p2.id}`, t.uniteAdmin).expect(200)).body;
    expect(view.consumer.name).toBe('Test Consumer Delta');
  });

  it('access log records every view and reveal and cannot be changed; revoke locks out; purge deletes the data', async () => {
    const log = (await req('get', '/admin/ht/log', t.uniteAdmin).expect(200)).body;
    const actions = log.map((l: any) => l.action);
    for (const a of ['unlock', 'unlock_failed', 'import', 'list', 'view', 'reveal_contact', 'visit', 'proposal']) expect(actions).toContain(a);
    expect(log.find((l: any) => l.action === 'reveal_contact').detail.reason).toBe('Call to fix a visit');
    await expect(sql(`update ht_access_log set action = 'x'`)).rejects.toThrow(/append-only/);
    await expect(sql(`delete from ht_access_log`)).rejects.toThrow(/append-only/);

    const grant = (await req('get', '/admin/ht', t.uniteAdmin).expect(200)).body.grants.find((g: any) => g.email === ACCOUNTS.asha);
    await req('post', `/admin/ht/grants/${grant.id}/revoke`, t.uniteAdmin).expect(200);
    await req('get', '/ht/consumers', t.asha).expect(403);

    await req('post', '/admin/ht/purge', t.uniteAdmin, { confirm: 'yes' }).expect(400);
    expect((await req('post', '/admin/ht/purge', t.uniteAdmin, { confirm: 'DELETE ALL HT DATA' }).expect(200)).body.deleted).toBe(4);
    expect(await sql(`select count(*)::int n from ht_consumers`)).toEqual([{ n: 0 }]);
  });
});
