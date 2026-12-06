import { z } from 'zod';

/**
 * "What best describes you?" — the member's own answer, used only to put the most useful modules first.
 * It never hides or locks anything: every module stays in the menu and on the All features page.
 * Module keys match the web navigation (apps/web/lib/navigation.ts).
 */
export const PERSONAS = [
  { key: 'installer', label: 'Solar installer or EPC contractor', hint: 'Win solar and project work, build teams, get paid on milestones', modules: ['tenders', 'opportunities', 'unite-solar', 'collaboration', 'projects', 'micro', 'powerroi', 'earnings'] },
  { key: 'consultant', label: 'Consultant or sales agent', hint: 'Introduce customers, protect your leads, earn commission', modules: ['comearn', 'leads', 'opportunities', 'business-offers', 'collab', 'earnings'] },
  { key: 'manufacturer', label: 'Manufacturer or supplier', hint: 'Sell through Unite, fill spare capacity, launch new products', modules: ['dealer', 'board', 'powertek', 'capacity', 'product-factory', 'business-offers', 'pools'] },
  { key: 'trader', label: 'Trader or exporter', hint: 'Buy, sell, barter and find markets abroad', modules: ['trading', 'global', 'business-offers', 'pools', 'opportunities', 'earnings'] },
  { key: 'owner', label: 'Roof, land or property owner', hint: 'Earn from roofs and land with solar and property', modules: ['unite-solar', 'powerroi', 'energy', 'ventures', 'comearn'] },
  { key: 'energy_buyer', label: 'Business that buys power', hint: 'Cut power costs with solar, open access and green power', modules: ['powertrade', 'energy', 'powerroi', 'unite-solar'] },
  { key: 'investor', label: 'Investor', hint: 'Back projects, ventures and new products', modules: ['invest', 'venture-ai', 'product-factory', 'launch', 'projects'] },
  { key: 'store', label: 'Store or franchise owner', hint: 'Run a Unite store or franchise', modules: ['dealer', 'ventures', 'earnings', 'books'] },
  { key: 'all', label: 'Something else — show me everything', hint: 'The standard menu, grouped by task', modules: [] },
] as const satisfies readonly { key: string; label: string; hint: string; modules: readonly string[] }[];

export type PersonaKey = (typeof PERSONAS)[number]['key'];
export const PERSONA_KEYS = PERSONAS.map((p) => p.key) as [PersonaKey, ...PersonaKey[]];
export const PersonaSchema = z.enum(PERSONA_KEYS);
export const personaFor = (key: string | null | undefined) => PERSONAS.find((p) => p.key === key) ?? null;
