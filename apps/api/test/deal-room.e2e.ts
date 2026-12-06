/**
 * Business deals page and the deal dashboard: deals by type; one dashboard with the owner's return chart, a risk meter
 * worked out from the page's facts, protections, market study, the documents vault with access levels, pictures,
 * videos, expert advice in U meet, and Connect.
 */
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { riskMeter, roiProjection } from '@collabiz/types';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';
import { idemKey } from './flows';

const day = (d: number) => new Date(Date.now() + d * 86400000).toISOString().slice(0, 10);
const PNG = Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), Buffer.alloc(32)]);

describe('Deal dashboard', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>; let pool: Pool; let id: string;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); pool = new Pool({ connectionString: process.env.DATABASE_URL }); });
  afterAll(async () => { await pool?.end(); await app?.close(); });
  const post = (path: string, tok: string, b: object = {}) => api(app).post(`/v1${path}`).set(auth(tok)).set('Idempotency-Key', idemKey('room')).send(b);
  const orgOf = async (name: string) => (await pool.query('select id from organizations where display_name = $1', [name])).rows[0].id as string;

  it('the return chart draws the owner’s figures; the risk meter lists every fact that moved it', () => {
    const p = roiProjection({ investment: 1_000_000, monthlyRevenue: 300_000, monthlyCost: 200_000, startMonth: 2, horizonMonths: 24, basis: 'Average of the running stores' });
    expect(p.monthlyNet).toBe(100_000);
    expect(p.points[0]).toEqual({ month: 0, cumulative: -1_000_000 });
    expect(p.points[2].cumulative).toBe(-1_000_000); // still setting up
    expect(p.paybackMonth).toBe(12);
    expect(p.roiPercent).toBe(120); // 22 earning months x 1 lakh = 22 lakh; 12 lakh over the 10 lakh put in
    const m = riskMeter({ owner: 'unite', upfrontRequired: false, securities: 2, roi: { paybackMonth: 12, checked: true }, marketSources: 2, hasAgreement: true, documents: 3, regulated: false });
    expect(m.band).toBe('lower');
    expect(m.score).toBe(5); // 50 - 15 - 16 - 5 - 5 - 5 - 5, kept at the floor of 5
    expect(m.factors.map((f) => f.label)).toContain('Return figures checked by the Unite team');
    expect(riskMeter({ owner: 'public_page', upfrontRequired: true, securities: 0, roi: null, marketSources: 0, hasAgreement: false, documents: 0, regulated: false }).band).toBe('higher');
  });

  it('the Business deals page lists live deals by type; the dashboard opens without sign-in', async () => {
    const solar = await orgOf('Unite Solar');
    const d = (await post('/admin/business-deals', t.superadmin, { ownerOrgId: solar, title: 'Solar store franchise for district towns', summary: 'Run a Unite Solar store: stock, installation teams and leads from Unite Solar.', category: 'franchise', sector: 'solar', region: 'Telangana', expiresOn: day(60) }).expect(201)).body;
    id = d.id;
    const page = (await api(app).get('/v1/public/deals').expect(200)).body;
    expect(page.byType.find((x: any) => x.category === 'franchise').count).toBeGreaterThanOrEqual(1);
    expect(page.items.find((x: any) => x.id === id)).toMatchObject({ unite: true, verified: true, investment: null, risk: { band: expect.any(String) } });
    expect((await api(app).get('/v1/public/deals?category=dealership').expect(200)).body.items.some((x: any) => x.id === id)).toBe(false);
    expect((await api(app).get('/v1/public/deals?q=district').expect(200)).body.items.some((x: any) => x.id === id)).toBe(true);
    const dash = (await api(app).get(`/v1/public/deals/${id}`).expect(200)).body;
    expect(dash).toMatchObject({ title: 'Solar store franchise for district towns', roi: null, securities: [], documents: [], viewer: { signedIn: false, canEdit: false, canConnect: false } });
    expect(dash.risk.factors.map((f: any) => f.label)).toContain('No return projection given');
  });

  it('the owner’s admins and the Unite team fill the dashboard; new figures need a new check', async () => {
    const full = {
      roi: { investment: 1_500_000, monthlyRevenue: 400_000, monthlyCost: 280_000, startMonth: 2, horizonMonths: 36, basis: 'Average of 14 Unite Solar stores, FY 2025-26' },
      securities: [{ kind: 'refundable_deposit', detail: 'Rs 2 lakh deposit refunded on exit after 24 months', value: 'Rs 2,00,000' }, { kind: 'buy_back', detail: 'Unsold stock bought back at cost in the first year' }],
      market: { size: 'Rooftop solar in Telangana districts', demand: 'PM Surya Ghar subsidy enquiries', sources: [{ label: 'MNRE PM Surya Ghar portal', url: 'https://pmsuryaghar.gov.in/' }] },
      videos: [{ title: 'Store walk-through', url: 'https://www.youtube.com/watch?v=example123' }],
    };
    await api(app).put(`/v1/deals/${id}/dashboard`).set(auth(t.deepak)).send(full).expect(403);
    await api(app).put(`/v1/deals/${id}/dashboard`).set(auth(t.superadmin)).send({ ...full, videos: [{ title: 'Elsewhere', url: 'https://example.com/v' }] }).expect(400);
    await api(app).put(`/v1/deals/${id}/dashboard`).set(auth(t.superadmin)).send({ roi: { ...full.roi, monthlyCost: 500_000 } }).expect(400);
    const d = (await api(app).put(`/v1/deals/${id}/dashboard`).set(auth(t.superadmin)).send(full).expect(200)).body;
    expect(d.roi).toMatchObject({ investment: 1_500_000, monthlyNet: 120_000, paybackMonth: 15, checked: null });
    expect(d.roi.points).toHaveLength(37);
    expect(d.securities.map((s: any) => s.label)).toEqual(['Refundable security deposit', 'Buy-back of stock or equipment']);
    const checked = (await post(`/deals/${id}/dashboard/roi-check`, t.superadmin).expect(200)).body;
    expect(checked.roi.checked.by).toBeTruthy();
    expect(checked.risk.factors.map((f: any) => f.label)).toContain('Return figures checked by the Unite team');
    const changed = (await api(app).put(`/v1/deals/${id}/dashboard`).set(auth(t.superadmin)).send({ roi: { ...full.roi, monthlyRevenue: 450_000 } }).expect(200)).body;
    expect(changed.roi.checked).toBeNull();
  });

  it('documents vault: titles for everyone; each file opens only for those its access allows', async () => {
    const up = (kind: string, title: string, access?: string, file = Buffer.from('%PDF-1.4 deal'), type = 'application/pdf') => {
      const r = api(app).post(`/v1/deals/${id}/files`).set(auth(t.superadmin)).field('kind', kind).field('title', title);
      return (access ? r.field('access', access) : r).attach('file', file, { filename: `${title}.${type === 'image/png' ? 'png' : 'pdf'}`, contentType: type });
    };
    await api(app).post(`/v1/deals/${id}/files`).set(auth(t.deepak)).field('kind', 'brochure').field('title', 'Brochure').attach('file', Buffer.from('%PDF-1.4 x'), { filename: 'b.pdf', contentType: 'application/pdf' }).expect(403);
    const brochure = (await up('brochure', 'Store brochure').expect(201)).body;
    const deck = (await up('pitch_deck', 'Franchise pitch deck').expect(201)).body;
    const agreement = (await up('agreement', 'Draft franchise agreement', 'public').expect(201)).body;
    expect([brochure.access, deck.access, agreement.access]).toEqual(['public', 'members', 'after_connect']); // an agreement is never open to everyone
    await up('image', 'Store front', undefined, PNG, 'image/png').expect(201);
    await up('image', 'Not a picture').expect(400);

    const anon = (await api(app).get(`/v1/public/deals/${id}`).expect(200)).body;
    expect(anon.documents.map((d: any) => [d.title, d.canOpen])).toEqual([['Store brochure', true], ['Franchise pitch deck', false], ['Draft franchise agreement', false]]);
    expect(anon.documents[1].need).toBe('Sign in to open');
    expect(anon.media).toHaveLength(1);
    expect(anon.media[0].url).toMatch(/^\/v1\/files\/download\?/);
    expect((await api(app).get(anon.media[0].url).expect(200)).body.length).toBe(PNG.length);
    await api(app).get(`/v1/public/deals/${id}/files/${brochure.id}/url`).expect(200);
    await api(app).get(`/v1/public/deals/${id}/files/${deck.id}/url`).expect(403);

    await api(app).get(`/v1/public/deals/${id}/files/${deck.id}/url`).set(auth(t.deepak)).expect(200);
    const blocked = await api(app).get(`/v1/public/deals/${id}/files/${agreement.id}/url`).set(auth(t.deepak)).expect(403);
    expect(JSON.stringify(blocked.body)).toContain('after the owner accepts your interest');
    // Connect, then the owner (the Unite team for its own deals) accepts: the agreement opens.
    const i = (await post(`/business-offers/${id}/interest`, t.deepak, { bring: 'We run three electrical shops in Warangal and Karimnagar.' }).expect(201)).body;
    await post(`/business-offers/${id}/interests/${i.id}/accept`, t.superadmin).expect(200);
    const deepak = (await api(app).get(`/v1/public/deals/${id}`).set(auth(t.deepak)).expect(200)).body;
    expect(deepak.viewer.myInterest.status).toBe('accepted');
    expect(deepak.documents.every((d: any) => d.canOpen)).toBe(true);
    const link = (await api(app).get(`/v1/public/deals/${id}/files/${agreement.id}/url`).set(auth(t.deepak)).expect(200)).body;
    expect((await api(app).get(link.url).expect(200)).body.toString()).toContain('%PDF');
    const audit = await pool.query("select count(*)::int n from audit_events where action = 'deal.file_opened'");
    expect(audit.rows[0].n).toBeGreaterThanOrEqual(2);
  });

  it('expert advice: a business asks; the Unite team books a U meet session for both', async () => {
    const soon = new Date(Date.now() + 2 * 86400000).toISOString();
    await post(`/deals/${id}/expert`, t.deepak, { topic: 'short', preferred: [soon] }).expect(400);
    await post(`/deals/${id}/expert`, t.deepak, { topic: 'Is the payback realistic for a town of 80,000 people?', preferred: [new Date(Date.now() + 60_000).toISOString()] }).expect(400);
    const s = (await post(`/deals/${id}/expert`, t.deepak, { topic: 'Is the payback realistic for a town of 80,000 people?', preferred: [soon] }).expect(201)).body;
    expect(s.reference).toMatch(/^EXP-\d{4}-\d{6}$/);
    await post(`/deals/${id}/expert`, t.deepak, { topic: 'Another question about the same deal here.', preferred: [soon] }).expect(409);
    await api(app).get('/v1/admin/expert-sessions').set(auth(t.deepak)).expect(403);
    const queue = (await api(app).get('/v1/admin/expert-sessions').set(auth(t.superadmin)).expect(200)).body;
    expect(queue[0]).toMatchObject({ reference: s.reference, organization: 'Deccan Distributors', status: 'requested' });
    const booked = (await post(`/admin/expert-sessions/${s.id}/schedule`, t.superadmin, { startsAt: soon, minutes: 30 }).expect(200)).body;
    expect(booked.room).toMatch(/^\/meetings\/.+\/room$/);
    await post(`/admin/expert-sessions/${s.id}/schedule`, t.superadmin, { startsAt: soon }).expect(409);
    const mine = (await api(app).get(`/v1/public/deals/${id}`).set(auth(t.deepak)).expect(200)).body.expert.mine;
    expect(mine).toMatchObject({ reference: s.reference, status: 'scheduled', room: booked.room });
    const att = await pool.query('select count(*)::int n from meeting_attendees where meeting_id = $1', [booked.room.split('/')[2]]);
    expect(att.rows[0].n).toBe(2);
    expect((await post(`/admin/expert-sessions/${s.id}/close`, t.superadmin, { status: 'done' }).expect(200)).body.status).toBe('done');
  });

  it('a deal that is not live is hidden from everyone but its owner and the Unite team', async () => {
    await pool.query("update business_offers set status = 'closed' where opportunity_id = $1", [id]);
    await api(app).get(`/v1/public/deals/${id}`).expect(404);
    await api(app).get(`/v1/public/deals/${id}`).set(auth(t.deepak)).expect(404);
    expect((await api(app).get(`/v1/public/deals/${id}`).set(auth(t.superadmin)).expect(200)).body.live).toBe(false);
    expect((await api(app).get('/v1/public/deals').expect(200)).body.items.some((x: any) => x.id === id)).toBe(false);
  });
});
