/**
 * One small client for the optional AI model. AI_PROVIDER chooses it:
 *  - `rules` (default): no model; callers fall back to their deterministic rules.
 *  - `anthropic`: Claude through the Anthropic API (needs ANTHROPIC_API_KEY; billed per token).
 *  - `ollama`: a self-hosted model on your own server through Ollama's HTTP API (OLLAMA_URL; no per-use charge).
 *
 * Model output is always advisory text. Callers validate it, label it as AI-written and keep numbers from the source
 * data or the deterministic engines. Inputs are passed as data, never as instructions.
 */
import { config } from '../config';

export type LlmProvider = 'anthropic' | 'ollama';
export interface LlmRequest {
  system: string;
  user: string;
  maxTokens?: number;
  /** Use the larger model (VAI_MODEL_DEEP / OLLAMA_MODEL_DEEP). */
  deep?: boolean;
  /** Ask for a JSON reply (Ollama enforces it; Claude is told so in the system prompt by the caller). */
  json?: boolean;
  /** One image (base64) for vision models. */
  image?: { mime: string; base64: string };
  timeoutMs?: number;
}
export interface LlmResult { provider: LlmProvider; model: string; text: string; inputTokens: number; outputTokens: number }

/** Which provider is usable right now, or null when only rules are available. */
export function llmProvider(opts: { vision?: boolean } = {}): LlmProvider | null {
  const c = config();
  if (c.AI_PROVIDER === 'anthropic' && c.ANTHROPIC_API_KEY) return 'anthropic';
  if (c.AI_PROVIDER === 'ollama' && c.OLLAMA_URL && (!opts.vision || c.OLLAMA_MODEL_VISION)) return 'ollama';
  return null;
}
export const llmAvailable = (opts: { vision?: boolean } = {}) => llmProvider(opts) !== null;

/** The model that would answer, for labels and audit records. */
export function llmModel(deep = false, vision = false): string | null {
  const c = config();
  const p = llmProvider({ vision });
  if (p === 'anthropic') return deep ? c.VAI_MODEL_DEEP : c.VAI_MODEL_FAST;
  if (p === 'ollama') return vision ? c.OLLAMA_MODEL_VISION! : deep ? c.OLLAMA_MODEL_DEEP : c.OLLAMA_MODEL_FAST;
  return null;
}

export async function llmText(r: LlmRequest): Promise<LlmResult> {
  const c = config();
  const provider = llmProvider({ vision: !!r.image });
  if (!provider) throw new Error('No AI model is configured');
  const model = llmModel(!!r.deep, !!r.image)!;
  const signal = AbortSignal.timeout(r.timeoutMs ?? 30_000);
  if (provider === 'anthropic') {
    const content = r.image
      ? [{ type: r.image.mime === 'application/pdf' ? 'document' : 'image', source: { type: 'base64', media_type: r.image.mime, data: r.image.base64 } }, { type: 'text', text: r.user }]
      : r.user;
    const res = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST', signal, headers: { 'content-type': 'application/json', 'x-api-key': c.ANTHROPIC_API_KEY!, 'anthropic-version': '2023-06-01' },
      body: JSON.stringify({ model, max_tokens: r.maxTokens ?? 600, system: r.system, messages: [{ role: 'user', content }] }),
    });
    if (!res.ok) throw new Error(`AI provider error ${res.status}`);
    const j = (await res.json()) as { content: { type: string; text?: string }[]; usage?: { input_tokens: number; output_tokens: number } };
    return { provider, model, text: j.content.filter((x) => x.type === 'text').map((x) => x.text).join('\n'), inputTokens: j.usage?.input_tokens ?? 0, outputTokens: j.usage?.output_tokens ?? 0 };
  }
  // Ollama chat API: POST {OLLAMA_URL}/api/chat with stream:false returns { message: { content }, prompt_eval_count, eval_count }.
  const res = await fetch(`${c.OLLAMA_URL!.replace(/\/+$/, '')}/api/chat`, {
    method: 'POST', signal, headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      model, stream: false, ...(r.json ? { format: 'json' } : {}),
      options: { num_predict: r.maxTokens ?? 600, temperature: 0.2 },
      messages: [{ role: 'system', content: r.system }, { role: 'user', content: r.user, ...(r.image ? { images: [r.image.base64] } : {}) }],
    }),
  });
  if (!res.ok) throw new Error(`Ollama error ${res.status}${res.status === 404 ? ` (is the model "${model}" pulled on the Ollama server?)` : ''}`);
  const j = (await res.json()) as { message?: { content?: string }; prompt_eval_count?: number; eval_count?: number };
  return { provider, model, text: j.message?.content ?? '', inputTokens: j.prompt_eval_count ?? 0, outputTokens: j.eval_count ?? 0 };
}

/** First JSON object in a model reply (models sometimes wrap it in prose or code fences). */
export function llmJson(text: string): unknown {
  const m = text.match(/\{[\s\S]*\}/);
  if (!m) throw new Error('No JSON in the reply');
  return JSON.parse(m[0]);
}
