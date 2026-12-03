/** Typed, validated runtime configuration. Defaults are development-only; production refuses dev secrets. */
import { z } from 'zod';

/** Optional setting: an empty value (e.g. `KEY=` in an env file) counts as not set. */
const opt = <T extends z.ZodTypeAny>(t: T) => z.preprocess((v) => (v === '' ? undefined : v), t.optional());
const bool = z.preprocess((v) => v === true || v === 'true' || v === '1', z.boolean());

const Env = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  API_PORT: z.coerce.number().default(4000),
  DATABASE_URL: z.string().default('postgres://postgres:postgres@localhost:5432/collabiz'),
  REDIS_URL: z.string().default('redis://localhost:6379'),
  JWT_ACCESS_SECRET: z.string().min(16).default('dev-access-secret-change-me'),
  JWT_REFRESH_SECRET: z.string().min(16).default('dev-refresh-secret-change-me'),
  FIELD_ENCRYPTION_KEY: z.string().regex(/^[0-9a-f]{64}$/i).default('0'.repeat(64)),
  DOWNLOAD_URL_SECRET: z.string().min(16).default('dev-download-secret-change-me'),
  CORS_ORIGINS: z.string().default('http://localhost:3000,http://localhost:3001,http://localhost:8081'),
  STORAGE_DRIVER: z.enum(['local', 's3']).default('local'),
  STORAGE_LOCAL_DIR: z.string().default('./storage'),
  MAIL_DRIVER: z.enum(['outbox', 'smtp']).default('outbox'),
  /** smtp(s)://user:pass@host:port — any provider (Zoho, Google Workspace, Amazon SES, SendGrid, Brevo…). Required when MAIL_DRIVER=smtp. */
  SMTP_URL: z.string().optional(),
  /** Sender shown on e-mails, e.g. "COLLABIZ <no-reply@your-domain>". Must be a domain the SMTP provider has verified. */
  MAIL_FROM: z.string().default('COLLABIZ <no-reply@localhost>'),
  /** Public address of the partner web app; used to build absolute links in e-mails. */
  WEB_BASE_URL: z.string().url().default('http://localhost:3000'),
  /** Number of proxies in front of the API whose X-Forwarded-For entries are trusted (2 when the web runs on Vercel). */
  TRUST_PROXY_HOPS: z.coerce.number().int().min(0).max(5).default(1),
  IDENTITY_PROVIDER: z.enum(['local', 'oidc']).default('local'),
  AI_PROVIDER: z.enum(['rules', 'anthropic', 'ollama']).default('rules'),
  ANTHROPIC_API_KEY: opt(z.string()),
  /** Self-hosted models through Ollama (AI_PROVIDER=ollama), e.g. http://ollama:11434 on a private network. Never expose Ollama to the internet. */
  OLLAMA_URL: opt(z.string().url()),
  OLLAMA_MODEL_FAST: z.string().default('qwen2.5:7b'),
  OLLAMA_MODEL_DEEP: z.string().default('qwen2.5:14b'),
  /** Optional vision model for reading bill photos (e.g. qwen2.5vl:7b). Leave empty to read bills by hand. */
  OLLAMA_MODEL_VISION: opt(z.string()),
  /** English AI summaries for opportunities whose notice is not in English (BIE). Off by default; at most 30 per source run. */
  BIE_AI_SUMMARIES: z.enum(['true', 'false']).default('false').transform((v) => v === 'true'),
  VAI_MODEL_FAST: z.string().default('claude-haiku-5-5'),
  VAI_MODEL_DEEP: z.string().default('claude-sonnet-5-5'),
  VAI_PRICE_FAST_IN: z.coerce.number().default(0), VAI_PRICE_FAST_OUT: z.coerce.number().default(0),
  VAI_PRICE_DEEP_IN: z.coerce.number().default(0), VAI_PRICE_DEEP_OUT: z.coerce.number().default(0),
  /** WhatsApp Business Cloud API (Meta). Messages are sent only when token and phone-number id are set; otherwise they are logged as not sent. */
  WHATSAPP_TOKEN: opt(z.string()),
  WHATSAPP_PHONE_NUMBER_ID: opt(z.string()),
  /** App secret: verifies the X-Hub-Signature-256 header on incoming webhooks. Required for the webhook to accept messages. */
  WHATSAPP_APP_SECRET: opt(z.string()),
  /** Token you choose and enter in Meta's webhook settings (GET verification). */
  WHATSAPP_VERIFY_TOKEN: opt(z.string()),
  /** The business number members message, digits only with country code, e.g. 919876543210 — shown with link codes. */
  WHATSAPP_BUSINESS_NUMBER: opt(z.string().regex(/^\d{10,15}$/)),
  WHATSAPP_GRAPH_VERSION: z.string().default('v21.0'),
  /** Tests / offline demos: read saved source pages (<code>.html) from this folder instead of the internet. */
  WEB_FEED_FIXTURE_DIR: opt(z.string()),
  /** Growth Desk outreach sending. Off until a separate marketing e-mail domain/service is configured; approved drafts wait. */
  GROWTH_SENDING_ENABLED: bool.default(false),
  /** Unite Industry Club operator shown in the Club terms. Defaults are Unite Group's published company details; confirm the contracting entity with counsel. */
  CLUB_OPERATOR_NAME: z.string().min(3).default('Unite Developers Global Inc.'),
  CLUB_OPERATOR_ADDRESS: z.string().min(5).default('202, Ashoka Capitol, Park View Enclave, Banjara Hills, Hyderabad, Telangana 500034, India'),
  CLUB_OPERATOR_PHONE: z.string().min(5).default('+91 96676 60773'),
  /** SOLBID (Unite's sealed-bid solar marketplace): origin only, e.g. https://solbid.example — no path. Off when unset. */
  SOLBID_API_URL: opt(z.string().url()),
  /** Shared secret for signed calls both ways; must equal COLLABIZ_SHARED_SECRET on SOLBID. */
  SOLBID_SHARED_SECRET: opt(z.string().min(16)),
  /** ERPNext (HR, payroll, accounting — Phases B and C). Base URL of the site, and token auth for a dedicated integration user. */
  ERPNEXT_URL: opt(z.string().url()),
  ERPNEXT_API_KEY: z.string().optional(),
  ERPNEXT_API_SECRET: z.string().optional(),
  /** Accounts chosen by the CA for posting partner commission to ERPNext (Finance). */
  ERPNEXT_COMMISSION_EXPENSE_ACCOUNT: z.string().optional(),
  ERPNEXT_COMMISSION_PAYABLE_ACCOUNT: z.string().optional(),
  ERPNEXT_TDS_PAYABLE_ACCOUNT: z.string().optional(),
  ERPNEXT_GST_INPUT_ACCOUNT: z.string().optional(),
  /** ERPNext item group for products sent from the COLLABIZ catalogue (default "Products", which ERPNext creates). */
  ERPNEXT_ITEM_GROUP: z.string().optional(),
  ESIGN_PROVIDER: z.string().default('local'),
  /** Video provider for meeting rooms: local/none (scheduling, agenda, minutes only) or jitsi. */
  MEETING_PROVIDER: z.string().default('local'),
  /** Mobile push: 'none' (default) or 'expo'. EXPO_ACCESS_TOKEN is optional (needed when the Expo project enforces it). */
  PUSH_PROVIDER: z.enum(['none', 'expo']).default('none'),
  EXPO_ACCESS_TOKEN: z.string().optional(),
  MEETING_JITSI_BASE_URL: z.string().url().default('https://meet.jit.si'),
  /** Self-hosted Jitsi with token authentication (AUTH_TYPE=jwt): only invited attendees can join; the organiser moderates. */
  MEETING_JITSI_APP_ID: opt(z.string()),
  MEETING_JITSI_APP_SECRET: opt(z.string().min(32)),
  /** Shows the 'demonstration environment' ribbon; demo seeds are refused in production regardless. */
  DEMO_MODE: bool.default(false),
  FEATURE_INVESTOR_DATA_ROOM: bool.default(false),
  FEATURE_FINANCE_INTRODUCTIONS: bool.default(false),
  FEATURE_POWERTRADE: bool.default(true),
  FEATURE_VENTURE_AI: bool.default(true),
  FEATURE_COMEARN: bool.default(true),
  ACCESS_TOKEN_TTL_SEC: z.coerce.number().default(900),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().default(14),
  /** Two-person approval threshold for payouts and awards (minor units, default ₹5 lakh). §7.1 */
  DUAL_APPROVAL_THRESHOLD: z.coerce.number().default(5_00_000_00),
  /** Expose OTP codes in API responses for local development / automated tests only. */
  DEV_EXPOSE_OTP: bool.default(false),
  /** Serve interactive OpenAPI UI at /docs. Defaults off in production. */
  EXPOSE_API_DOCS: bool.optional(),
  /** Login/registration attempts per minute per client (§7.1 rate limiting). */
  AUTH_RATE_LIMIT: z.coerce.number().int().positive().default(20),
  /** Requests per minute per client IP across the whole API. Client IP comes from X-Forwarded-For set by the load balancer. */
  API_RATE_LIMIT: z.coerce.number().int().positive().default(300),
});
export type AppConfig = z.infer<typeof Env>;

let cached: AppConfig | null = null;
export function config(): AppConfig {
  if (cached) return cached;
  const parsed = Env.parse(process.env);
  if (parsed.NODE_ENV === 'production') {
    for (const k of ['JWT_ACCESS_SECRET', 'JWT_REFRESH_SECRET', 'DOWNLOAD_URL_SECRET'] as const) {
      if (parsed[k].includes('dev-')) throw new Error(`${k} must be set to a strong secret in production`);
    }
    if (/^0+$/.test(parsed.FIELD_ENCRYPTION_KEY)) throw new Error('FIELD_ENCRYPTION_KEY must be set in production');
    if (parsed.DEV_EXPOSE_OTP) throw new Error('DEV_EXPOSE_OTP cannot be enabled in production');
    if (parsed.MAIL_DRIVER === 'smtp' && !parsed.SMTP_URL) throw new Error('SMTP_URL must be set when MAIL_DRIVER=smtp');
  }
  cached = parsed;
  return parsed;
}
export const resetConfigForTests = () => {
  cached = null;
};
