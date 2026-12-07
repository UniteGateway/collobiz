/**
 * Business deals on the home page: the live count and list for everyone, "Connect" (an expression of interest the
 * deal owner accepts or declines), manual entry by the Unite team, and the deal agent, which only drafts deals
 * from an approved public page for a person to check.
 */
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';
import { idemKey } from './flows';
import { classifyDeal, draftsFrom } from '../src/modules/collab/deal-agent';

const day = (d: number) => new Date(Date.now() + d * 86400000).toISOString().slice(0, 10);
const RSS = `<?xml version="1.0"?><rss><channel><title>Notices</title>
<item><title>Franchise partners wanted for solar service centres</title><link>https://notices.example.org/n/101</link><description>District-level franchise partners in Telangana for installation and service.</description></item>
<item><title>Dealers wanted: electrical switchgear</title><link>https://notices.example.org/n/102</link><description>Appointment of dealers across Karnataka.</description></item>
<item><title>Annual report 2025 published</title><link>https://notices.example.org/n/103</link><description>The board has published the annual report.</description></item>
</channel></rss>`;

describe('Business deals', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>; let pool: Pool;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); pool = new Pool({ connectionString: process.env.DATABASE_URL }); });
  afterAll(async () => { jest.restoreAllMocks(); await pool?.end(); await app?.close(); });
  const post = (path: string, tok: string, b: object = {}) => api(app).post(`/v1${path}`).set(auth(tok)).set('Idempotency-Key', idemKey('deals')).send(b);
  const orgOf = async (name: string) => (await pool.query('select id from organizations where display_name = $1', [name])).rows[0].id as string;

  it('the deal agent’s rules: deal words find the type; other news is skipped; nothing is invented', () => {
    expect(classifyDeal('Dealers wanted for switchgear')).toBe('dealership');
    expect(classifyDeal('Expression of interest for a solar park developer')).toBe('strategic_partnership');
    expect(classifyDeal('Annual report published')).toBeNull();
    const d = draftsFrom(RSS, 'https://notices.example.org/feed');
    expect(d.map((x) => [x.category, x.region, x.link])).toEqual([
      ['franchise', 'Telangana', 'https://notices.example.org/n/101'],
      ['dealership', 'Karnataka', 'https://notices.example.org/n/102'],
    ]);
    expect(d[0].city).toBeNull(); // the page names no city
    expect(draftsFrom('<a href="/jv">Joint venture partner sought for a cold-storage project</a><a href="/x">Contact</a>', 'https://co.example.com/partners').map((x) => x.link)).toEqual(['https://co.example.com/jv']);
  });

  let dealId: string;
  it('manual entry: the Unite team adds a deal for a Unite Group company and it is live at once; others cannot', async () => {
    const solar = await orgOf('Unite Solar');
    const deal = { ownerOrgId: solar, title: 'Solar store franchise for district towns', summary: 'Run a Unite Solar store: stock, installation teams and leads from Unite Solar.', category: 'franchise', sector: 'solar', region: 'Telangana', expiresOn: day(60) };
    await post('/admin/business-deals', t.ravi, deal).expect(403);
    await post('/admin/business-deals', t.superadmin, { ...deal, ownerOrgId: await orgOf('Deccan Distributors') }).expect(400);
    const d = (await post('/admin/business-deals', t.superadmin, deal).expect(201)).body;
    dealId = d.id;
    expect(d).toMatchObject({ status: 'active', source: 'unite', sourceLabel: 'Added by the Unite team' });
    const pub = (await api(app).get('/v1/public/business-deals').expect(200)).body; // no sign-in
    expect(pub.total).toBeGreaterThanOrEqual(1);
    expect(pub.byType.find((x: any) => x.category === 'franchise').count).toBeGreaterThanOrEqual(1);
    expect(pub.items.find((x: any) => x.id === dealId)).toMatchObject({ publisher: 'Unite Solar', sourceUrl: null, categoryLabel: 'Franchise opportunity' });
  });

  it('Connect: a business sends interest once; the owner sees it without contact details until accepting', async () => {
    await api(app).post(`/v1/business-offers/${dealId}/interest`).send({ bring: 'We run three solar shops in Warangal.' }).expect(401);
    await post(`/business-offers/${dealId}/interest`, t.deepak, { bring: 'short' }).expect(400);
    const i = (await post(`/business-offers/${dealId}/interest`, t.deepak, { bring: 'We run three electrical shops in Warangal and Karimnagar.', message: 'Keen to open two stores.' }).expect(201)).body;
    expect(i.reference).toMatch(/^EOI-\d{4}-\d{6}$/);
    await post(`/business-offers/${dealId}/interest`, t.deepak, { bring: 'We run three electrical shops in Warangal.' }).expect(409);
    await post(`/business-offers/${dealId}/interest`, t.uniteAdmin, { bring: 'We are the owner of this deal ourselves.' }).expect(400);
    const owner = (await api(app).get(`/v1/business-offers/${dealId}`).set(auth(t.uniteAdmin)).expect(200)).body;
    expect(owner.interests).toHaveLength(1);
    expect(owner.interests[0]).toMatchObject({ organization: 'Deccan Distributors', status: 'sent', contact: null });
    const note = (await pool.query("select n.title from notifications n join users u on u.id = n.user_id where u.email = 'unite.admin@collabiz.local' order by n.created_at desc limit 1")).rows[0].title;
    expect(note).toContain('New interest in');
    await post(`/business-offers/${dealId}/interests/${i.id}/accept`, t.deepak).expect(403);
    await post(`/business-offers/${dealId}/interests/${i.id}/accept`, t.superadmin).expect(200); // the Unite team answers for deals it entered
    await post(`/business-offers/${dealId}/interests/${i.id}/decline`, t.superadmin).expect(409);
    const mine = (await api(app).get(`/v1/business-offers/${dealId}`).set(auth(t.deepak)).expect(200)).body.myInterest;
    expect(mine.status).toBe('accepted');
    expect(mine.contact.email).toBe('superadmin@collabiz.local');
    expect((await api(app).get(`/v1/business-offers/${dealId}`).set(auth(t.uniteAdmin)).expect(200)).body.interests[0].contact.email).toBe('deepak@deccan.example');
  });

  it('the deal agent: an approved source is read once; deals are drafted for review, never published by themselves', async () => {
    const solar = await orgOf('Unite Solar');
    const src = { name: 'Example notices', url: 'https://notices.example.org/feed', kind: 'government_notice', ownerOrgId: solar, approvalNote: 'Public notice board; its terms allow reading.' };
    await post('/admin/deal-sources', t.ravi, src).expect(403);
    const s = (await post('/admin/deal-sources', t.superadmin, src).expect(201)).body;
    expect(s.enabled).toBe(false);
    await post(`/admin/deal-sources/${s.id}/run`, t.superadmin).expect(409); // off until enabled
    await api(app).patch(`/v1/admin/deal-sources/${s.id}`).set(auth(t.superadmin)).send({ enabled: true }).expect(200);
    const seen: string[] = [];
    jest.spyOn(global, 'fetch').mockImplementation(async (input: any) => {
      const url = String(input); seen.push(url);
      return url.endsWith('/robots.txt') ? new Response('User-agent: *\nDisallow: /private', { status: 200 }) : new Response(RSS, { status: 200 });
    });
    const run = (await post(`/admin/deal-sources/${s.id}/run`, t.superadmin).expect(200)).body;
    expect(run).toMatchObject({ drafted: 2, known: 0, found: 2 });
    expect(seen).toEqual(['https://notices.example.org/robots.txt', 'https://notices.example.org/feed']);
    expect((await post(`/admin/deal-sources/${s.id}/run`, t.superadmin).expect(200)).body).toMatchObject({ drafted: 0, known: 2 });
    // Drafts wait in the checks queue and are not public
    const queue = (await api(app).get('/v1/admin/business-offers?status=pending_verification').set(auth(t.superadmin)).expect(200)).body.filter((x: any) => x.source === 'agent');
    expect(queue.map((x: any) => x.sourceUrl).sort()).toEqual(['https://notices.example.org/n/101', 'https://notices.example.org/n/102']);
    expect((await api(app).get('/v1/public/business-deals?limit=24').expect(200)).body.items.some((x: any) => x.source === 'agent')).toBe(false);
    // Approval needs the source check, then the deal is live with its source link
    const id = queue.find((x: any) => x.sourceUrl.endsWith('/101')).id;
    await post(`/admin/business-offers/${id}/moderate`, t.superadmin, { decision: 'approve', checks: ['publisher_kyb_verified'] }).expect(400);
    expect((await post(`/admin/business-offers/${id}/moderate`, t.superadmin, { decision: 'approve', checks: ['source_checked', 'duplicate_check_done'] }).expect(200)).body.status).toBe('active');
    const live = (await api(app).get('/v1/public/business-deals?limit=24').expect(200)).body.items.find((x: any) => x.id === id);
    expect(live).toMatchObject({ source: 'agent', sourceUrl: 'https://notices.example.org/n/101', sourceLabel: 'Found by the AI agent · checked by the Unite team', region: 'Telangana' });
    // robots.txt is honoured
    (global.fetch as jest.Mock).mockImplementation(async (input: any) => (String(input).endsWith('/robots.txt') ? new Response('User-agent: *\nDisallow: /', { status: 200 }) : new Response(RSS, { status: 200 })));
    const err = (await post(`/admin/deal-sources/${s.id}/run`, t.superadmin).expect(400)).body;
    expect(JSON.stringify(err)).toContain('robots.txt');
  });
});
