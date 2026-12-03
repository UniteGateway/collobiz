/**
 * POWERROI API: calculation (blueprint figures), saved projects and who can see them, scenarios, comparison, Excel
 * export with live formulas, approved sharing, and administrator-managed default assumptions.
 */
import type { INestApplication } from '@nestjs/common';
import ExcelJS from 'exceljs';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

describe('POWERROI', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const put = (p: string, tok: string, b: object = {}) => api(app).put(`/v1${p}`).set(auth(tok)).send(b);
  const patch = (p: string, tok: string, b: object = {}) => api(app).patch(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));

  it('lists the calculators with defaults and calculates the blueprint BESS case on the server', async () => {
    const c = (await get('/powerroi/calculators', t.asha).expect(200)).body;
    expect(c.calculators.map((x: any) => x.type)).toEqual(expect.arrayContaining(['solar', 'wind', 'bess', 'hybrid', 'iex', 'loan', 'captive', 'boot', 'solar_cost']));
    const r = (await post('/powerroi/calculate', t.asha, { type: 'bess', input: { omPerYear: 0 } }).expect(200)).body;
    expect(r.result.daily).toMatchObject({ dischargeKwh: 9000, chargeKwh: 10000, chargingCost: 30000, revenue: 45000, margin: 15000 });
    expect(r.result.annual.marginBeforeOm).toBeCloseTo(5475000, 2);
    expect(r.formulaVersion).toMatch(/^powerroi-/);
    await post('/powerroi/calculate', t.asha, { type: 'nuclear', input: {} }).expect(400);
    await api(app).post('/v1/powerroi/calculate').send({ type: 'bess', input: {} }).expect(401);
  });

  let solarId = ''; let bessId = '';
  it('saves projects privately; the organisation sees a project only when it is shared', async () => {
    const s = (await post('/powerroi/projects', t.asha, { name: 'Anantapur 1 MW solar', type: 'solar', input: { dcMwp: 1, acMw: 1 }, location: 'Anantapur', state: 'Andhra Pradesh' }).expect(201)).body;
    solarId = s.id;
    expect(s.summary.projectIrr).toBeGreaterThan(0);
    expect(s.summary.investment).toBe(35000000);
    const b = (await post('/powerroi/projects', t.asha, { name: 'BESS 4.5 MWh', type: 'bess', input: {}, sharedWithOrg: true }).expect(201)).body;
    bessId = b.id;
    // Rohit is in Asha's company (Volt EPC); Ravi is not.
    const rohit = (await get('/powerroi/projects', t.rohit).expect(200)).body.map((p: any) => p.id);
    expect(rohit).toContain(bessId); expect(rohit).not.toContain(solarId);
    await get(`/powerroi/projects/${solarId}`, t.ravi).expect(404);
    await get(`/powerroi/projects/${bessId}`, t.ravi).expect(404);
    await patch(`/powerroi/projects/${bessId}`, t.rohit, { name: 'Changed' }).expect(403); // shared to read, not to change
    const one = (await get(`/powerroi/projects/${solarId}`, t.asha).expect(200)).body;
    expect(one.result.cf.rows).toHaveLength(25);
  });

  it('updates recompute the summary; scenarios are stored per project', async () => {
    const u = (await patch(`/powerroi/projects/${solarId}`, t.asha, { input: { ppaTariff: 5 } }).expect(200)).body;
    expect(u.summary.sellingPrice).toBe(5);
    await put(`/powerroi/projects/${solarId}/scenarios`, t.asha, { name: 'Conservative', input: { ppaTariff: 4 } }).expect(200);
    await put(`/powerroi/projects/${solarId}/scenarios`, t.asha, { name: 'Optimistic', input: { ppaTariff: 5.5 } }).expect(200);
    const one = (await get(`/powerroi/projects/${solarId}`, t.asha).expect(200)).body;
    expect(one.scenarios.map((s: any) => s.name)).toEqual(['Conservative', 'Optimistic']);
    expect(one.scenarios[0].summary.projectIrr).toBeLessThan(one.scenarios[1].summary.projectIrr);
  });

  it('compares projects and highlights the best per metric', async () => {
    const c = (await post('/powerroi/compare', t.asha, { projectIds: [solarId, bessId], save: 'Solar vs BESS' }).expect(200)).body;
    expect(c.projects).toHaveLength(2);
    expect(c.best.investment).toBeTruthy();
    expect(c.note).toMatch(/No single project is ranked best/);
    await post('/powerroi/compare', t.ravi, { projectIds: [solarId, bessId] }).expect(404);
  });

  it('exports Excel with editable assumptions and live formulas, and records the export', async () => {
    const x = (await get(`/powerroi/projects/${solarId}/export.xlsx`, t.asha).expect(200)).body;
    expect(x.fileName).toMatch(/\.xlsx$/);
    const wb = new ExcelJS.Workbook(); await wb.xlsx.load(Buffer.from(x.base64, 'base64') as unknown as ArrayBuffer);
    expect(wb.worksheets.map((w) => w.name)).toEqual(['Assumptions', 'Cash flow', 'Returns']);
    const cf = wb.getWorksheet('Cash flow')!;
    expect((cf.getCell('D3').value as any).formula).toBe('B3*C3');
    expect((cf.getCell('C3').value as any).formula).toMatch(/Assumptions!\$B\$\d+/);
    expect((cf.getCell('G3').value as any).formula).toBe('D3-E3-F3');
    expect((wb.getWorksheet('Returns')!.getCell('B3').value as any).formula).toMatch(/^IRR\(/);
    const one = (await get(`/powerroi/projects/${solarId}`, t.asha).expect(200)).body;
    expect(one.reports[0]).toMatchObject({ kind: 'xlsx' });
  });

  it('sharing needs explicit confirmation and shares only the chosen fields', async () => {
    await post(`/powerroi/projects/${solarId}/share`, t.asha, { purpose: 'business_offer', fields: ['type'] }).expect(400);
    const s = (await post(`/powerroi/projects/${solarId}/share`, t.asha, { purpose: 'business_offer', fields: ['type', 'capacity'], confirm: true }).expect(201)).body;
    expect(s.prefill.title).not.toMatch(/Anantapur/);            // the name was not chosen
    expect(s.prefill.summary).not.toMatch(/IRR|crore|Anantapur/); // returns, investment and location were not chosen
    expect(s.prefill.summary).toMatch(/Capacity: 1 MW/);
    await post(`/powerroi/projects/${bessId}/share`, t.rohit, { purpose: 'business_offer', fields: ['type'], confirm: true }).expect(403);
  });

  it('administrators manage default assumptions; members cannot', async () => {
    await get('/admin/powerroi/assumptions', t.asha).expect(403);
    await put('/admin/powerroi/assumptions/solar', t.uniteAdmin, { inputs: { ppaTariff: 4.25 }, note: 'Market review Nov 2026' }).expect(200);
    const c = (await get('/powerroi/calculators', t.asha).expect(200)).body;
    expect(c.calculators.find((x: any) => x.type === 'solar').defaults.ppaTariff).toBe(4.25);
    await put('/admin/powerroi/assumptions/solar', t.asha, { inputs: {} }).expect(403);
    await post(`/powerroi/projects/${solarId}/archive`, t.asha).expect(200);
    expect((await get('/powerroi/projects', t.asha).expect(200)).body.map((p: any) => p.id)).not.toContain(solarId);
  });
});
