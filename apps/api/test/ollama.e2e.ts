/**
 * Self-hosted AI through Ollama (AI_PROVIDER=ollama). A stand-in Ollama server on localhost answers /api/chat the way
 * Ollama does, so the tests need no GPU. Covers: the shared client, English summaries of foreign-language TED notices
 * (labelled drafts, written once), the Finder's free-text reader (codes validated; rules when Ollama is down),
 * Venture AI's zero per-use cost, and bill photos needing a vision model.
 */
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';
import type { INestApplication } from '@nestjs/common';
import { resetConfigForTests } from '../src/config';
import { llmAvailable, llmProvider, llmText } from '../src/common/llm';
import { VentureAiProvider } from '../src/modules/venture-ai/provider';
import { api, auth, bootApp, loginAll, resetDatabase, seed } from './helpers';

interface Call { model: string; format?: string; messages: { role: string; content: string; images?: string[] }[] }
const calls: Call[] = [];
let down = false;
const fake: Server = createServer((req, res) => {
  let b = '';
  req.on('data', (c) => (b += c));
  req.on('end', () => {
    if (down || req.url !== '/api/chat') { res.writeHead(down ? 503 : 404); res.end('{}'); return; }
    const j = JSON.parse(b) as Call; calls.push(j);
    const sys = j.messages[0].content;
    const content = /map a business description/.test(sys)
      ? JSON.stringify({ businessTypes: ['contractor_epc', 'not_a_real_code'], goals: ['tenders_epc'], resources: [] })
      : /summarise public procurement notices/.test(sys) ? 'A municipal buyer is purchasing photovoltaic installations. The notice gives the scope in its original language.'
      : 'Hello from the stand-in model.';
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ model: j.model, message: { role: 'assistant', content }, done: true, prompt_eval_count: 42, eval_count: 17 }));
  });
});

describe('Self-hosted AI (Ollama)', () => {
  let app: INestApplication; let t: Awaited<ReturnType<typeof loginAll>>;
  beforeAll(async () => {
    await new Promise<void>((r) => fake.listen(0, '127.0.0.1', r));
    Object.assign(process.env, { AI_PROVIDER: 'ollama', OLLAMA_URL: `http://127.0.0.1:${(fake.address() as AddressInfo).port}`, BIE_AI_SUMMARIES: 'true', WEB_FEED_FIXTURE_DIR: join(__dirname, 'fixtures/web-feed') });
    delete process.env.OLLAMA_MODEL_VISION;
    resetConfigForTests();
    await resetDatabase(); await seed(); app = await bootApp(); t = await loginAll(app);
  });
  afterAll(async () => {
    await app?.close(); fake.close();
    for (const k of ['AI_PROVIDER', 'OLLAMA_URL', 'BIE_AI_SUMMARIES']) delete process.env[k];
    resetConfigForTests();
  });
  const post = (p: string, tok: string, b: object = {}) => api(app).post(`/v1${p}`).set(auth(tok)).send(b);
  const get = (p: string, tok: string) => api(app).get(`/v1${p}`).set(auth(tok));

  it('the shared client talks to Ollama’s chat API with the configured model', async () => {
    expect(llmProvider()).toBe('ollama');
    expect(llmAvailable({ vision: true })).toBe(false); // no vision model set
    const r = await llmText({ system: 'Be brief.', user: 'Hi', json: true, maxTokens: 50 });
    expect(r).toMatchObject({ provider: 'ollama', model: 'qwen2.5:7b', text: 'Hello from the stand-in model.', inputTokens: 42, outputTokens: 17 });
    const c = calls.at(-1)!;
    expect(c.format).toBe('json');
    expect(c.messages.map((m) => m.role)).toEqual(['system', 'user']);
  });

  it('writes English drafts for foreign-language TED notices once, labelled, without touching source fields', async () => {
    calls.length = 0;
    const r = (await post('/admin/web-feed/sources/ted/run', t.uniteAdmin).expect(200)).body;
    expect(r).toMatchObject({ status: 'ok', found: 3 });
    expect(calls.filter((c) => /summarise/.test(c.messages[0].content))).toHaveLength(3); // Czech, Slovak, Polish
    expect(calls[0].messages[1].content).toMatch(/<notice lang="(ces|slk|pol)">/);
    const items = (await get('/admin/web-feed/items?status=pending&source=ted', t.uniteAdmin).expect(200)).body;
    const svk = items.find((i: any) => i.country === 'SVK');
    expect(svk.aiSummary).toMatchObject({ model: 'ollama:qwen2.5:7b' });
    expect(svk.aiSummary.note).toMatch(/AI summary \(draft\)/);
    expect(svk.value).toBe('EUR 820,000'); // still from the source
    calls.length = 0;
    await post('/admin/web-feed/sources/ted/run', t.uniteAdmin).expect(200);
    expect(calls).toHaveLength(0); // unchanged items keep their summary
  });

  it('Finder free text: Ollama’s codes are validated against the lists; rules take over when Ollama is down', async () => {
    const intent = (await post('/collab/intents', t.ravi, { businessTypes: [], goals: [], resources: [], note: 'We build rooftop solar plants and want government work' }).expect(201)).body;
    const s = (await post('/collab/matches/search', t.ravi, { intentId: intent.id }).expect(201)).body;
    expect(s.run.engine).toBe('rules+ai');
    expect(s.inferred.businessTypes).toContain('contractor_epc');
    expect(s.inferred.businessTypes).not.toContain('not_a_real_code');
    down = true;
    try {
      const s2 = (await post('/collab/matches/search', t.ravi, { intentId: intent.id }).expect(201)).body;
      expect(s2.run.engine).toBe('rules');
    } finally { down = false; }
  });

  it('Venture AI shows the self-hosted model with no per-use cost', () => {
    const p = app.get(VentureAiProvider);
    expect(p.providerName()).toBe('ollama');
    expect(p.estimate('strategy')).toEqual({ provider: 'ollama', model: 'qwen2.5:14b', costPaise: 0 });
    expect(p.estimate('research').model).toBe('qwen2.5:7b');
  });
});
