/**
 * Trust Score, WhatsApp Collab and Bill-to-proposal on the real API.
 */
import { createHmac } from 'node:crypto';
import type { INestApplication } from '@nestjs/common';
import { resetConfigForTests } from '../src/config';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

process.env.WHATSAPP_APP_SECRET = 'test-app-secret';
process.env.WHATSAPP_VERIFY_TOKEN = 'test-verify';
process.env.WHATSAPP_BUSINESS_NUMBER = '919800000001';
resetConfigForTests();

describe('Trust Score, WhatsApp Collab, Bill-to-proposal', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); });
  afterAll(async () => { await app?.close(); });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));
  const hook = (payload: object, secret = 'test-app-secret') => {
    const raw = JSON.stringify(payload);
    return api(app).post('/v1/public/whatsapp/webhook').set('Content-Type', 'application/json').set('X-Hub-Signature-256', `sha256=${createHmac('sha256', secret).update(raw).digest('hex')}`).send(raw);
  };
  const msg = (from: string, text: string, id: string) => ({ entry: [{ changes: [{ value: { messages: [{ id, from, type: 'text', text: { body: text } }] } }] }] });

  // ------------------------------------------------------------------ Trust
  it('Trust Score: explainable components that add up, tips, history; others see points only; unverified businesses hidden', async () => {
    const me = (await get('/trust/me', t.asha).expect(200)).body;
    expect(me.score).toBeGreaterThanOrEqual(0); expect(me.score).toBeLessThanOrEqual(100);
    expect(me.components.map((c: any) => c.key)).toEqual(['identity', 'delivery', 'payment', 'agreements', 'reviews', 'tenure', 'disputes']);
    expect(Math.round(me.components.reduce((s: number, c: any) => s + c.points, 0))).toBe(me.score);
    expect(me.components.find((c: any) => c.key === 'identity').points).toBeGreaterThanOrEqual(14); // Volt EPC is KYB-verified
    expect(me.history.length).toBe(1);
    expect(me.note).toMatch(/not a credit rating/);
    const v = (await get('/trust/me', t.vikram).expect(200)).body; // GreenBuild: KYB submitted, not verified
    expect(v.components.find((c: any) => c.key === 'identity').points).toBeLessThan(14);
    expect(v.tips[0]).toMatch(/verification/);
    const orgs = (await get('/auth/me', t.asha).expect(200)).body;
    const voltId = orgs.activeOrg?.id ?? orgs.memberships?.[0]?.organizationId;
    const other = (await get(`/trust/orgs/${voltId}`, t.ravi).expect(200)).body;
    expect(other).toMatchObject({ score: me.score, bandLabel: me.bandLabel });
    expect(other.components[0]).not.toHaveProperty('detail');
    const gb = (await get('/auth/me', t.vikram).expect(200)).body;
    await get(`/trust/orgs/${gb.activeOrg?.id ?? gb.memberships?.[0]?.organizationId}`, t.ravi).expect(404);
    const badges = (await get(`/trust/badges?ids=${voltId}`, t.ravi).expect(200)).body;
    expect(badges[0]).toMatchObject({ orgId: voltId, score: me.score });
    await get('/trust/badges?ids=not-an-id', t.ravi).expect(400);
  });

  it('Trust badges appear on live offers in the Finder (not for confidential publishers)', async () => {
    const r = (await post('/collab/matches/preview', t.deepak, { businessTypes: ['office_bpo', 'contractor_epc'], goals: ['find_customers', 'bpo_work', 'tenders_epc'], resources: [] }).expect(200)).body;
    for (const o of r.offers) {
      if (o.publisher === 'Confidential publisher') expect(o.trust).toBeNull();
      else expect(o.trust === null || typeof o.trust.score === 'number').toBe(true);
      expect(o).not.toHaveProperty('ownerOrgId');
    }
  });

  // ------------------------------------------------------------------ WhatsApp
  it('WhatsApp webhook: verify handshake, signature required, unlinked numbers told how to link', async () => {
    await api(app).get('/v1/public/whatsapp/webhook?hub.mode=subscribe&hub.verify_token=wrong&hub.challenge=42').expect(403);
    const ok = await api(app).get('/v1/public/whatsapp/webhook?hub.mode=subscribe&hub.verify_token=test-verify&hub.challenge=42').expect(200);
    expect(ok.text).toBe('42');
    await hook(msg('919811111111', 'hi', 'wamid.1'), 'wrong-secret').expect(403);
    const r = (await hook(msg('919811111111', 'hi', 'wamid.2')).expect(200)).body;
    expect(r).toMatchObject({ received: true, handled: 1 });
  });

  it('WhatsApp Collab: link with a code, find, details, apply with consent — same rules as the web — then STOP', async () => {
    const code = (await post('/me/whatsapp/link-code', t.ravi).expect(200)).body;
    expect(code.code).toMatch(/^\d{6}$/); expect(code.waLink).toContain('wa.me/919800000001');
    const phone = '919822222222';
    let n = 10;
    const say = async (text: string) => { await hook(msg(phone, text, `wamid.${++n}`)).expect(200); };
    await say('LINK 000000');
    await say(`LINK ${code.code}`);
    let st = (await get('/me/whatsapp/link', t.ravi).expect(200)).body;
    expect(st).toMatchObject({ linked: true, connected: false });
    // Dedupe: the same provider message id twice is handled once.
    await hook(msg(phone, 'MENU', 'wamid.dup')).expect(200); await hook(msg(phone, 'MENU', 'wamid.dup')).expect(200);
    await say('1');        // find
    await say('4');        // Contractor / EPC
    await say('1,2');      // goals (first two shown for a contractor)
    await say('1,2');      // resources (first two shown for a contractor)
    await say('Rooftop solar installation team in Ahmedabad');
    const log = (await get('/me/whatsapp/messages', t.ravi).expect(200)).body;
    const results = log.filter((m: any) => m.direction === 'out').map((m: any) => m.body).join('\n');
    expect(results).toMatch(/Your best collaborations/);
    expect(results).toMatch(/Unite Solar EPC partner/);
    expect(log.filter((m: any) => m.direction === 'out').every((m: any) => m.status === 'not_connected')).toBe(true); // nothing claimed as delivered
    expect(log.filter((m: any) => m.direction === 'in' && m.body === 'MENU').length).toBe(1);
    // Apply to the EPC partner programme through WhatsApp.
    const lines = results.split('\n').filter((l: string) => /^\*\d+\./.test(l));
    const idx = lines.findIndex((l: string) => l.includes('Unite Solar EPC partner')) + 1;
    expect(idx).toBeGreaterThan(0);
    await say(`DETAILS ${idx}`);
    await say(`APPLY ${idx}`);
    await say('450');                // capacity installed
    await say('GJ/EC/2019/1182');    // licence
    await say('SKIP');               // years (optional)
    await say('YES');
    const log2 = (await get('/me/whatsapp/messages', t.ravi).expect(200)).body.map((m: any) => m.body).join('\n');
    expect(log2).toMatch(/Application sent/);
    const apps = (await get('/collab/applications', t.ravi).expect(200)).body;
    expect(apps.find((a: any) => a.program.code === 'unite_solar_epc')).toMatchObject({ status: 'submitted' });
    expect(apps.find((a: any) => a.program.code === 'unite_solar_epc').answers).toMatchObject({ mwDone: 450, licence: 'GJ/EC/2019/1182' });
    // Applying again is refused with the same rule as the web.
    await say('1'); await say('4'); await say('1,2'); await say('1,2'); await say('SKIP');
    const outs = (await get('/me/whatsapp/messages', t.ravi).expect(200)).body.filter((m: any) => m.direction === 'out');
    const latest = outs.reverse().find((m: any) => /Your best collaborations/.test(m.body)).body.split('\n').filter((l: string) => /^\*\d+\./.test(l));
    await say(`APPLY ${latest.findIndex((l: string) => l.includes('Unite Solar EPC partner')) + 1}`);
    const log3 = (await get('/me/whatsapp/messages', t.ravi).expect(200)).body.map((m: any) => m.body).join('\n');
    expect(log3).toMatch(/already applied/);
    await say('MENU'); await say('3');
    expect((await get('/me/whatsapp/messages', t.ravi).expect(200)).body.map((m: any) => m.body).join('\n')).toMatch(/Trust score: \d+\/100/);
    await say('STOP');
    await say('MENU');
    const last = (await get('/me/whatsapp/messages', t.ravi).expect(200)).body;
    expect(last[last.length - 1]).toMatchObject({ direction: 'in', body: 'MENU' }); // no reply after STOP
    st = (await get('/me/whatsapp/link', t.ravi).expect(200)).body;
    expect(st.optedOut).toBe(true);
  });

  it('WhatsApp preview in the browser runs the same conversation without sending', async () => {
    const a = (await post('/me/whatsapp/preview', t.deepak, { text: 'hi' }).expect(200)).body;
    expect(a.replies[0]).toMatch(/1 · Find collaborations/);
    const b = (await post('/me/whatsapp/preview', t.deepak, { text: '3' }).expect(200)).body;
    expect(b.replies[0]).toMatch(/Trust score/);
    const log = (await get('/me/whatsapp/messages', t.deepak).expect(200)).body;
    expect(log.filter((m: any) => m.direction === 'out').every((m: any) => m.status === 'simulated')).toBe(true);
    expect((await get('/me/whatsapp/link', t.deepak).expect(200)).body.linked).toBe(false); // preview is not a real link
  });

  // ------------------------------------------------------------------ Bill-to-proposal
  it('Bill-to-proposal: compares kit, EPC and PPA from the confirmed bill and suggests one; partners only', async () => {
    const site = { segment: 'commercial', region: 'IN-GJ', monthlyUnits: 9000, tariff: 900, sanctionedLoadKw: 80, roofAreaSqft: 9000 };
    const r = (await post('/solar/compare', t.asha, { site }).expect(200)).body;
    expect(r.options.map((o: any) => o.model)).toEqual(['kit', 'epc', 'ppa']);
    const epc = r.options.find((o: any) => o.model === 'epc');
    expect(epc.ok).toBe(true);
    expect(epc.calc.total).toBeGreaterThan(0);
    expect(epc.calc.savings.yearOneSavings).toBeGreaterThan(0);
    expect(['kit', 'epc', 'ppa']).toContain(r.suggested);
    expect(r.note).toMatch(/Indicative/);
    const small = (await post('/solar/compare', t.asha, { site: { segment: 'residential', region: 'IN-GJ', monthlyUnits: 250, tariff: 700 } }).expect(200)).body;
    expect(small.options.find((o: any) => o.model === 'ppa').ok).toBe(false); // PPA has a minimum size
    await post('/solar/compare', t.vikram, { site }).expect(403); // not a verified partner
  });
});
