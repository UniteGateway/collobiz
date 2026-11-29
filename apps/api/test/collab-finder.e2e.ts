/**
 * Smart Collab Finder on the real API: options, prefill, instant ranking with reasons, eligibility that text cannot
 * bypass, saved runs, applications (duplicates, closed programmes, missing answers), manager review, notifications,
 * ACTION OS, saved-search alerts and tenant isolation.
 */
import type { INestApplication } from '@nestjs/common';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

describe('Smart Collab Finder', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const patch = (p: string, tok: string, b: object = {}) => api(app).patch(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));
  let k = 0;
  const applyReq = (tok: string, b: object) => api(app).post('/v1/collab/applications').set(auth(tok)).set('Idempotency-Key', `finder-test-${Date.now()}-${++k}`).send(b);
  const prog = (r: any, code: string) => r.programs.find((p: any) => p.code === code);

  it('serves the taxonomy and seeds the programme catalogue with honest statuses', async () => {
    const o = (await get('/collab/config/options', t.ravi).expect(200)).body;
    expect(o.businessTypes.filter((b: any) => b.primary)).toHaveLength(8);
    expect(o.goals).toHaveLength(18);
    expect(o.resources).toHaveLength(19);
    const ps = (await get('/collab/programs', t.ravi).expect(200)).body;
    expect(ps.find((p: any) => p.code === 'xchange')).toMatchObject({ status: 'open', accepting: true, kind: 'module' });
    expect(ps.find((p: any) => p.code === 'roofz')).toMatchObject({ status: 'coming_soon', statusLabel: 'Coming soon', accepting: false });
    expect(ps.find((p: any) => p.code === 'unite_solar_investor')).toMatchObject({ status: 'invite_only' });
  });

  it('ranks instantly with reasons; a manufacturer seeking power savings gets POWERTRADE and live offers', async () => {
    const r = (await post('/collab/matches/preview', t.ravi, { businessTypes: ['manufacturer'], goals: ['discounted_power', 'sell_products'], resources: ['factory', 'products'] }).expect(200)).body;
    const pt = prog(r, 'powertrade');
    expect(pt).toMatchObject({ eligible: true, actionable: true, fit: 'strong' });
    expect(pt.reasons.map((x: any) => x.code)).toEqual(expect.arrayContaining(['type', 'goal', 'resource']));
    expect(r.programs.indexOf(pt)).toBeLessThan(6);
    expect(prog(r, 'unite_solar_supplier')).toMatchObject({ eligible: true, actionable: true });
    expect(r.note).toMatch(/not a probability/);
    // Offers carry no contact details.
    for (const o of r.offers) { expect(o).not.toHaveProperty('email'); expect(o).not.toHaveProperty('phone'); }
  });

  it('covers the main journeys: store → franchise, office → BPO, roof owner → ROOFZ, contractor → EPC, consultant → micro-contracts, trader → exports', async () => {
    const run = async (b: object) => (await post('/collab/matches/preview', t.ravi, b).expect(200)).body;
    const store = await run({ businessTypes: ['retail_store'], goals: ['become_franchise'], resources: ['shop'] });
    expect(prog(store, 'unite_solar_franchise')).toMatchObject({ eligible: true, applyHref: '/unite-solar/apply' });
    const office = await run({ businessTypes: ['office_bpo'], goals: ['bpo_work'], resources: ['office', 'team'] });
    expect(prog(office, 'bpo_office')).toMatchObject({ eligible: true, actionable: false, statusLabel: 'Coming soon' });
    expect(prog(office, 'bpo_office').alternative).toBeTruthy(); // an open alternative is suggested
    const roof = await run({ businessTypes: ['land_roof_owner'], goals: ['monetise_space'], resources: ['land_roof'] });
    expect(prog(roof, 'roofz')).toMatchObject({ eligible: true, fit: 'strong' });
    const epc = await run({ businessTypes: ['contractor_epc'], goals: ['tenders_epc'], resources: ['technical', 'team'] });
    expect(prog(epc, 'unite_solar_epc')).toMatchObject({ eligible: true, actionable: true });
    expect(prog(epc, 'tenders')).toMatchObject({ eligible: true });
    const consultant = await run({ businessTypes: ['consultant'], goals: ['extra_income'], resources: ['services'] });
    expect(prog(consultant, 'micro_contracts')).toMatchObject({ eligible: true, actionable: true });
    const trader = await run({ businessTypes: ['trader_exporter'], goals: ['export_import'], resources: ['export_network'] });
    expect(prog(trader, 'trading_exports')).toMatchObject({ eligible: true, actionable: true });
  });

  it('text and AI inference rank but never bypass eligibility; unverified businesses cannot act on verified-only programmes', async () => {
    const r = (await post('/collab/matches/preview', t.ravi, { businessTypes: ['consultant'], goals: [], resources: [], note: 'We manufacture steel structures in our factory and want lower electricity costs' }).expect(200)).body;
    expect(r.inferred.resources).toContain('factory');
    const sup = prog(r, 'unite_solar_supplier');
    expect(sup.reasons.some((x: any) => /read from your description/.test(x.text))).toBe(true);
    expect(sup.eligible).toBe(false); // requires a factory or products actually selected
    expect(sup.missing.join(' ')).toMatch(/You need/);
    const v = (await post('/collab/matches/preview', t.vikram, { businessTypes: ['manufacturer'], goals: ['exchange'], resources: ['products'] }).expect(200)).body;
    expect(prog(v, 'xchange')).toMatchObject({ eligible: true, actionable: false });
    expect(prog(v, 'xchange').missing).toContain('Verify your business to apply');
  });

  let intentId = ''; let runId = '';
  it('saves a versioned intent, runs a saved search with explanations, and prefills next time', async () => {
    await post('/collab/intents', t.ravi, {}).expect(400);
    const i = (await post('/collab/intents', t.ravi, { businessTypes: ['contractor_epc', 'consultant'], goals: ['tenders_epc', 'find_customers'], resources: ['technical', 'team', 'services'], state: 'gj',
      details: { team: { ignored: 'x' }, technical: {}, energy: { tariff: 9 } }, note: 'Rooftop solar EPC team in Ahmedabad' }).expect(201)).body;
    expect(i).toMatchObject({ version: 1, state: 'GJ' });
    expect(i.details).toEqual({}); // detail fields only for selected resources / energy goals
    intentId = i.id;
    const s = (await post('/collab/matches/search', t.ravi, { intentId }).expect(201)).body;
    expect(s.saved).toBe(true); expect(s.run.engine).toBe('rules'); runId = s.run.id;
    const stored = (await get(`/collab/matches/${runId}`, t.ravi).expect(200)).body;
    expect(stored.candidates.length).toBeGreaterThan(3);
    expect(stored.candidates[0].reasons.length).toBeGreaterThan(0);
    await get(`/collab/matches/${runId}`, t.deepak).expect(404); // other tenants never see it
    const up = (await patch(`/collab/intents/${intentId}`, t.ravi, { businessTypes: ['contractor_epc'], goals: ['tenders_epc'], resources: ['technical', 'team'], state: 'GJ' }).expect(200)).body;
    expect(up.version).toBe(2);
    const prof = (await get('/collab/finder/profile', t.ravi).expect(200)).body;
    expect(prof.intent).toMatchObject({ id: intentId, version: 2 });
    expect(prof.org).toMatchObject({ name: 'Sunrise Traders', verified: true });
  });

  let appId = '';
  it('applies once with consent and missing answers asked for; closed and module programmes refuse', async () => {
    await applyReq(t.ravi, { programCode: 'unite_solar_epc', answers: {}, consent: false }).expect(400);
    const miss = await applyReq(t.ravi, { programCode: 'unite_solar_epc', answers: { mwDone: 450 }, consent: true }).expect(400);
    expect(miss.body.message).toMatch(/Electrical licence number/);
    expect(miss.body.message).not.toMatch(/City/); // reused from the profile
    const a = (await applyReq(t.ravi, { programCode: 'unite_solar_epc', answers: { mwDone: 450, licence: 'GJ/EC/2019/1182' }, consent: true, intentId, runId }).expect(201)).body;
    expect(a).toMatchObject({ status: 'submitted', program: { code: 'unite_solar_epc' } });
    expect(a.code).toMatch(/^CPA-\d{4}-\d{6}$/);
    expect(a.profile).toMatchObject({ name: 'Sunrise Traders', city: 'Ahmedabad' });
    appId = a.id;
    const dup = await applyReq(t.ravi, { programCode: 'unite_solar_epc', answers: { mwDone: 1, licence: 'x' }, consent: true }).expect(409);
    expect(dup.body.message).toMatch(/already applied/);
    await applyReq(t.ravi, { programCode: 'roofz', answers: {}, consent: true }).expect(409); // coming soon
    await applyReq(t.ravi, { programCode: 'xchange', answers: {}, consent: true }).expect(400); // module: use its own flow
    const fr = await applyReq(t.ravi, { programCode: 'unite_solar_franchise', answers: {}, consent: true }).expect(409);
    expect(fr.body.applyHref).toBe('/unite-solar/apply');
    // Requirements come from the saved selections: Sunrise's intent has no factory or products.
    const sup = await applyReq(t.ravi, { programCode: 'unite_solar_supplier', answers: { products: 'Steel structures' }, consent: true }).expect(422);
    expect(sup.body.problems[0]).toMatch(/factory|products/i);
    await applyReq(t.vikram, { programCode: 'unite_solar_channel', answers: {}, consent: true }).expect(403); // verification first
    const mine = (await get('/collab/applications', t.ravi).expect(200)).body;
    expect(mine.map((x: any) => x.id)).toContain(appId);
    await get(`/collab/applications/${appId}`, t.deepak).expect(404);
  });

  it('the manager reviews: documents, commercial review and approval need notes; never auto-approved; ACTION OS and notifications follow', async () => {
    const notes = (await get('/notifications', t.uniteAdmin).expect(200)).body;
    expect(JSON.stringify(notes)).toMatch(/New application CPA-/);
    await post(`/admin/collab/applications/${appId}/status`, t.ravi, { to: 'under_review' }).expect(403);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'approved', note: 'Looks fine to us' }).expect(409); // not from submitted
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'under_review' }).expect(200);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'documents_required' }).expect(400);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'documents_required', note: 'Electrical contractor licence copy' }).expect(200);
    const board = (await get('/action-os/dashboard', t.ravi).expect(200)).body;
    expect(JSON.stringify(board)).toMatch(/Send the documents requested for Unite Solar EPC partner/);
    await post(`/collab/applications/${appId}/status`, t.ravi, { to: 'under_review', note: 'Licence uploaded to the vault' }).expect(200);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'eligible' }).expect(200);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'commercial_review', note: 'Work package rates for 2027 attached' }).expect(200);
    await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'approved', note: 'ok' }).expect(400);
    const ok = (await post(`/admin/collab/applications/${appId}/status`, t.uniteAdmin, { to: 'approved', note: 'Approved by Unite Solar projects head, ref US-EPC-2026-14' }).expect(200)).body;
    expect(ok.status).toBe('approved'); expect(ok.next.href).toBe('/contracts');
    expect(ok.history.map((h: any) => h.to)).toEqual(['submitted', 'under_review', 'documents_required', 'under_review', 'eligible', 'commercial_review', 'approved']);
    const mine = (await get('/notifications', t.ravi).expect(200)).body;
    expect(JSON.stringify(mine)).toMatch(/Approved/);
  });

  it('opening a programme records the approval, notifies watchers and saved-search alerts carry only new matches', async () => {
    await post('/collab/programs/roofz/notify', t.deepak, { on: true }).expect(200);
    const di = (await post('/collab/intents', t.deepak, { businessTypes: ['land_roof_owner'], goals: ['monetise_space'], resources: ['land_roof'] }).expect(201)).body;
    await post('/collab/searches/save', t.deepak, { intentId: di.id, alerts: true }).expect(200);
    await post('/admin/collab/searches/sweep', t.uniteAdmin).expect(200);
    const before = (await get('/notifications', t.deepak).expect(200)).body;
    expect(JSON.stringify(before)).not.toMatch(/new collaboration match/);
    await patch('/admin/collab/programs/roofz', t.ravi, { status: 'open', statusNote: 'whatever' }).expect(403);
    await patch('/admin/collab/programs/roofz', t.uniteAdmin, { status: 'open' }).expect(400);
    await patch('/admin/collab/programs/roofz', t.uniteAdmin, { status: 'open', statusNote: 'Opened by ROOFZ director, board note RZ-2026-03' }).expect(200);
    const sweep = (await post('/admin/collab/searches/sweep', t.uniteAdmin).expect(200)).body;
    expect(sweep.alerted).toBeGreaterThanOrEqual(1);
    const after = JSON.stringify((await get('/notifications', t.deepak).expect(200)).body);
    expect(after).toMatch(/ROOFZ rooftop business is open/);
    expect(after).toMatch(/new collaboration match/);
    // Closed again: no new applications.
    await patch('/admin/collab/programs/roofz', t.uniteAdmin, { status: 'closed' }).expect(200);
    await applyReq(t.deepak, { programCode: 'roofz', answers: { area: 4000 }, consent: true }).expect(409);
    // Unpublished programmes disappear from members.
    await patch('/admin/collab/programs/adbuz', t.uniteAdmin, { published: false }).expect(200);
    expect((await get('/collab/programs', t.deepak).expect(200)).body.some((p: any) => p.code === 'adbuz')).toBe(false);
  });

  it('admins manage programmes and see analytics; members cannot', async () => {
    await get('/admin/collab/programs', t.ravi).expect(403);
    const list = (await get('/admin/collab/programs', t.uniteAdmin).expect(200)).body;
    expect(list.find((p: any) => p.code === 'unite_solar_epc').applications.approved).toBe(1);
    await post('/admin/collab/programs', t.uniteAdmin, { code: 'Bad Code', title: 'x' }).expect(400);
    const n = (await post('/admin/collab/programs', t.uniteAdmin, { code: 'ev_charging_hosts', title: 'EV charging host partners', company: 'EV Saathi', summary: 'Host EV chargers at your store, office or parking and share charging revenue.', model: 'Revenue share', category: 'Energy', coverage: 'Cities', eligibility: 'Parking or frontage with a power connection', action: 'Apply', href: '/collab', businessTypes: ['retail_store'], resources: ['shop'] }).expect(201)).body;
    expect(n).toMatchObject({ code: 'ev_charging_hosts', status: 'coming_soon' });
    const a = (await get('/admin/collab/analytics', t.uniteAdmin).expect(200)).body;
    expect(a.totals.intents).toBeGreaterThanOrEqual(2);
    await get('/admin/collab/analytics', t.ravi).expect(403);
  });
});
