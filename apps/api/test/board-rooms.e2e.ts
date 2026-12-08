/**
 * Board Rooms: anyone creates a room; open rooms are listed and joining needs the owner's approval; invite-only rooms
 * are hidden; one-on-one rooms hold two; confidential rooms record each joiner's agreement; messages and proposals;
 * "Go live" makes a U meet meeting for the members; after signing, either party opens a private room for both.
 */
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';
import { idemKey } from './flows';

describe('Board Rooms', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>; let pool: Pool;
  beforeAll(async () => { await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app); pool = new Pool({ connectionString: process.env.DATABASE_URL }); });
  afterAll(async () => { await pool?.end(); await app?.close(); });
  const post = (path: string, tok: string, b: object = {}) => api(app).post(`/v1${path}`).set(auth(tok)).set('Idempotency-Key', idemKey('room')).send(b);
  const get = (path: string, tok?: string) => (tok ? api(app).get(`/v1${path}`).set(auth(tok)) : api(app).get(`/v1${path}`));
  const orgOf = async (name: string) => (await pool.query('select id from organizations where display_name = $1', [name])).rows[0].id as string;

  let open: any;
  it('anyone creates an open, confidential room; it is listed; joining needs the owner’s approval and the confidentiality agreement', async () => {
    open = (await post('/board-rooms', t.deepak, { title: 'Warangal electrical distribution partners', purpose: 'Find two partners to share a warehouse and distribution routes across Warangal district.', kind: 'deal', access: 'open', confidential: true }).expect(201)).body;
    expect(open).toMatchObject({ code: expect.stringMatching(/^BR-\d{4}-\d{6}$/), accessLabel: 'Open', me: { role: 'owner', status: 'active' } });
    expect(open.members).toHaveLength(1);
    expect(open.messages[0].body).toBe('Board room opened.');
    const listed = (await get('/public/board-rooms').expect(200)).body;
    expect(listed.find((r: any) => r.id === open.id)).toMatchObject({ owner: 'Deccan Distributors', members: 1, confidential: true });
    // A visitor sees the summary, not the discussion
    const anon = (await get(`/board-rooms/${open.id}`).expect(200)).body;
    expect(anon.messages).toEqual([]);
    expect(anon.me).toMatchObject({ signedIn: false, canRequest: false });
    await get(`/board-rooms/${open.id}/messages`, t.ravi).expect(403);
    await post(`/board-rooms/${open.id}/join`, t.ravi, { note: 'We run a 20,000 sq ft warehouse in Hanamkonda.' }).expect(400); // confidentiality not agreed
    const asked = (await post(`/board-rooms/${open.id}/join`, t.ravi, { note: 'We run a 20,000 sq ft warehouse in Hanamkonda.', acceptConfidentiality: true }).expect(200)).body;
    expect(asked.me.status).toBe('requested');
    await post(`/board-rooms/${open.id}/join`, t.ravi, { note: 'Again, please let us in to the room.', acceptConfidentiality: true }).expect(409);
    const owner = (await get(`/board-rooms/${open.id}`, t.deepak).expect(200)).body;
    expect(owner.requests).toHaveLength(1);
    expect(owner.requests[0].note).toContain('Hanamkonda');
    await post(`/board-rooms/${open.id}/members/${owner.requests[0].id}/approve`, t.ravi).expect(403);
    const after = (await post(`/board-rooms/${open.id}/members/${owner.requests[0].id}/approve`, t.deepak).expect(200)).body;
    expect(after.members.map((m: any) => m.confidentialityAccepted)).toEqual([true, true]);
    expect((await pool.query("select count(*)::int n from notifications n join users u on u.id = n.user_id where u.email = 'ravi@sunrise.example' and n.title like 'You are in:%'")).rows[0].n).toBe(1);
  });

  it('discussion and negotiation: messages are encrypted at rest; a proposal is accepted by the other side, not its author', async () => {
    await post(`/board-rooms/${open.id}/messages`, t.ravi, { body: 'We can give 6,000 sq ft from January.' }).expect(201);
    const msgs = (await post(`/board-rooms/${open.id}/messages`, t.deepak, { body: 'Proposal: ₹18 per sq ft per month, 3-year term, shared loading bay.', kind: 'proposal' }).expect(201)).body;
    const p = msgs.find((m: any) => m.kind === 'proposal');
    expect(p.proposal).toMatchObject({ status: 'open', canAnswer: false, canWithdraw: true });
    const raw = (await pool.query('select body from board_room_messages where id = $1', [p.id])).rows[0].body;
    expect(raw.startsWith('v1:')).toBe(true);
    expect(raw).not.toContain('sq ft');
    await post(`/board-rooms/${open.id}/proposals/${p.id}/accept`, t.deepak).expect(403);
    const done = (await post(`/board-rooms/${open.id}/proposals/${p.id}/accept`, t.ravi).expect(200)).body;
    expect(done.find((m: any) => m.id === p.id).proposal.status).toBe('accepted');
    expect(done[done.length - 1]).toMatchObject({ kind: 'system' });
    await post(`/board-rooms/${open.id}/proposals/${p.id}/decline`, t.ravi).expect(409);
  });

  it('Go live: one U meet meeting for every member; a later call returns the same meeting', async () => {
    const live = (await post(`/board-rooms/${open.id}/live`, t.ravi).expect(200)).body;
    expect(live.room).toMatch(/^\/meetings\/.+\/room$/);
    const again = (await post(`/board-rooms/${open.id}/live`, t.deepak).expect(200)).body;
    expect(again.meetingId).toBe(live.meetingId);
    expect((await pool.query('select count(*)::int n from meeting_attendees where meeting_id = $1', [live.meetingId])).rows[0].n).toBe(2);
    expect((await get(`/meetings/${live.meetingId}`, t.deepak).expect(200)).body.title).toContain('Board room:');
    expect((await get('/public/board-rooms').expect(200)).body.find((r: any) => r.id === open.id).live).toBe(true);
    await post(`/board-rooms/${open.id}/live`, t.asha).expect(403);
  });

  it('invite-only and one-on-one rooms are hidden; the owner invites by e-mail; one-on-one holds two people', async () => {
    const one = (await post('/board-rooms', t.asha, { title: 'Seed round: rooftop solar startup', purpose: 'A private conversation between our founders and one investor about the seed round.', kind: 'investor', access: 'one_on_one' }).expect(201)).body;
    expect(one.notice).toContain('does not arrange');
    expect((await get('/public/board-rooms').expect(200)).body.some((r: any) => r.id === one.id)).toBe(false);
    await get(`/board-rooms/${one.id}`, t.ravi).expect(404);
    await post(`/board-rooms/${one.id}/join`, t.ravi, { note: 'Let me in to this room please.' }).expect(404);
    await post(`/board-rooms/${one.id}/invite`, t.asha, { email: 'nobody@nowhere.example' }).expect(400);
    await post(`/board-rooms/${one.id}/invite`, t.asha, { email: 'ravi@sunrise.example', note: 'Would value your view as an investor.' }).expect(200);
    await post(`/board-rooms/${one.id}/invite`, t.asha, { email: 'deepak@deccan.example' }).expect(409); // two seats taken
    expect((await get(`/board-rooms/${one.id}`, t.ravi).expect(200)).body.me.status).toBe('invited');
    const mine = (await get('/board-rooms/mine', t.ravi).expect(200)).body;
    expect(mine.find((r: any) => r.id === one.id).myStatus).toBe('invited');
    const inRoom = (await post(`/board-rooms/${one.id}/accept`, t.ravi).expect(200)).body;
    expect(inRoom.members).toHaveLength(2);
    expect(inRoom.seatsLeft).toBe(0);
  });

  it('a deal’s room is opened only by its owner; the deal shows its open rooms', async () => {
    const solar = await orgOf('Unite Solar');
    const deal = (await post('/admin/business-deals', t.superadmin, { ownerOrgId: solar, title: 'Solar store franchise for district towns', summary: 'Run a Unite Solar store: stock, installation teams and leads from Unite Solar.', category: 'franchise', sector: 'solar', region: 'Telangana', expiresOn: new Date(Date.now() + 60 * 86400000).toISOString().slice(0, 10) }).expect(201)).body;
    await post('/board-rooms', t.deepak, { title: 'Room for somebody else’s deal', purpose: 'Trying to open a board room for a deal that belongs to another business.', kind: 'deal', access: 'open', dealId: deal.id }).expect(403);
    const r = (await post('/board-rooms', t.uniteAdmin, { title: 'Solar store franchise: live Q&A', purpose: 'Ask the Unite Solar team anything about running a store in your district.', kind: 'deal', access: 'open', dealId: deal.id }).expect(201)).body;
    expect(r.deal).toMatchObject({ id: deal.id });
    expect((await get(`/public/board-rooms?deal=${deal.id}`).expect(200)).body.map((x: any) => x.id)).toEqual([r.id]);
  });

  it('after signing: either party opens one private, confidential room with both businesses in it', async () => {
    const [deccan, sunrise] = [await orgOf('Deccan Distributors'), (await pool.query("select m.organization_id id from memberships m join users u on u.id = m.user_id where u.email = 'ravi@sunrise.example' limit 1")).rows[0].id];
    const by = (await pool.query("select id from users where email = 'deepak@deccan.example'")).rows[0].id;
    const c = (await pool.query("insert into contracts (code, kind, title, issuer_org_id, counterparty_org_id, status, created_by) values ('CTR-TEST-0001', 'contract', 'Warehouse sharing agreement', $1, $2, 'draft', $3) returning id", [deccan, sunrise, by])).rows[0].id;
    await post(`/board-rooms/from-agreement/${c}`, t.deepak).expect(409); // not signed yet
    await pool.query("update contracts set status = 'executed', executed_at = now() where id = $1", [c]);
    await post(`/board-rooms/from-agreement/${c}`, t.asha).expect(403);
    const r = (await post(`/board-rooms/from-agreement/${c}`, t.deepak).expect(200)).body;
    expect(r).toMatchObject({ access: 'invite', confidential: true, contract: { code: 'CTR-TEST-0001' } });
    expect(new Set(r.members.map((m: any) => m.org))).toEqual(new Set(['Deccan Distributors', r.members.find((m: any) => m.org !== 'Deccan Distributors').org]));
    const same = (await post(`/board-rooms/from-agreement/${c}`, t.ravi).expect(200)).body;
    expect(same.id).toBe(r.id);
    expect(same.me.status).toBe('active');
  });

  it('members leave; the owner removes and closes; a closed room takes no new messages', async () => {
    await post(`/board-rooms/${open.id}/leave`, t.deepak).expect(400); // the owner closes instead
    const d = (await get(`/board-rooms/${open.id}`, t.deepak).expect(200)).body;
    const ravi = d.members.find((m: any) => m.role !== 'owner');
    await api(app).delete(`/v1/board-rooms/${open.id}/members/${ravi.id}`).set(auth(t.deepak)).expect(200);
    await get(`/board-rooms/${open.id}/messages`, t.ravi).expect(403);
    expect((await post(`/board-rooms/${open.id}/join`, t.ravi, { note: 'Please let me back into the room.', acceptConfidentiality: true }).expect(403)).body.message).toContain('removed');
    await post(`/board-rooms/${open.id}/close`, t.deepak).expect(200);
    await post(`/board-rooms/${open.id}/messages`, t.deepak, { body: 'Anyone there?' }).expect(409);
    expect((await get('/public/board-rooms').expect(200)).body.some((r: any) => r.id === open.id)).toBe(false);
  });
});
