/**
 * U meet on a self-hosted Jitsi with token authentication: join links carry a signed token for that room only,
 * valid until 30 minutes after the meeting; the organiser is moderator; people not invited get no link.
 */
import { createHmac } from 'node:crypto';
import type { INestApplication } from '@nestjs/common';
import { Pool } from 'pg';
import { resetConfigForTests } from '../src/config';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

const SECRET = 'test-secret-that-is-long-enough-for-hs256-0123456789';
describe('U meet with self-hosted Jitsi (JWT)', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => {
    Object.assign(process.env, { MEETING_PROVIDER: 'jitsi', MEETING_JITSI_BASE_URL: 'https://meet.example.org', MEETING_JITSI_APP_ID: 'collabiz', MEETING_JITSI_APP_SECRET: SECRET });
    resetConfigForTests();
    await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app);
  });
  afterAll(async () => {
    await app?.close();
    for (const k of ['MEETING_PROVIDER', 'MEETING_JITSI_BASE_URL', 'MEETING_JITSI_APP_ID', 'MEETING_JITSI_APP_SECRET']) delete process.env[k];
    resetConfigForTests();
  });
  const uid = async (email: string) => { const p = new Pool({ connectionString: process.env.DATABASE_URL }); try { return (await p.query('select id from users where email = $1', [email])).rows[0].id as string; } finally { await p.end(); } };
  const decode = (url: string) => {
    const jwt = new URL(url).searchParams.get('jwt')!;
    const [h, p, s] = jwt.split('.');
    return { header: JSON.parse(Buffer.from(h, 'base64url').toString()), payload: JSON.parse(Buffer.from(p, 'base64url').toString()), valid: createHmac('sha256', SECRET).update(`${h}.${p}`).digest('base64url') === s, room: new URL(url).pathname.slice(1) };
  };

  it('signs a room-only token; organiser moderates; attendees join; others cannot', async () => {
    const ravi = await uid('ravi@sunrise.example');
    const m = (await api(app).post('/v1/umeet/instant').set(auth(t.asha)).send({ title: 'Token call', attendeeUserIds: [ravi] }).expect(201)).body;
    const host = (await api(app).get(`/v1/meetings/${m.id}`).set(auth(t.asha)).expect(200)).body.video;
    const guest = (await api(app).get(`/v1/meetings/${m.id}`).set(auth(t.ravi)).expect(200)).body.video;
    expect(host.secured).toBe(true);
    const a = decode(host.joinUrl), b = decode(guest.joinUrl);
    expect(a.valid && b.valid).toBe(true);
    expect(a.header).toEqual({ alg: 'HS256', typ: 'JWT' });
    expect(a.payload).toMatchObject({ aud: 'jitsi', iss: 'collabiz', sub: '*', room: a.room, moderator: true });
    expect(b.payload).toMatchObject({ room: a.room, moderator: false });
    expect(b.payload.context.user.name).toBe('Ravi Patel');
    expect(a.room).toMatch(/^collabiz-/);
    expect(a.payload.exp - Math.floor(Date.now() / 1000)).toBeGreaterThan(60 * 60); // meeting (60 min) + 30 min
    expect(a.payload.nbf).toBeLessThanOrEqual(Math.floor(Date.now() / 1000));
    await api(app).get(`/v1/meetings/${m.id}`).set(auth(t.meera)).expect(404);
  });
});
