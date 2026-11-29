/**
 * WhatsApp Collab (tested in test/whatsapp.e2e.ts). Members use the Smart Collab Finder from WhatsApp:
 *   link the number → choose what you do, why, what you have → explained matches → details → apply (with consent)
 *   → my applications → my trust score. STOP opts out, START opts back in.
 *
 *  - Linking proves the number: the member creates a code in COLLABIZ and sends "LINK <code>" from that WhatsApp number.
 *  - Every step reuses the Finder's own rules (same eligibility, ranking and application checks as the web), acting as
 *    the linked member in the linked organisation, never with platform roles.
 *  - Webhooks are accepted only with a valid X-Hub-Signature-256 (app secret). Replies are free-form messages inside the
 *    24-hour customer-service window opened by the member's message. Proactive alerts need approved templates (not built).
 *  - When the Cloud API is not configured, replies are logged as "not connected" — nothing is claimed as delivered.
 *  - "Preview" lets a signed-in member try the same conversation in the browser before WhatsApp is connected.
 */
import { Body, Controller, Delete, ForbiddenException, Get, HttpCode, Injectable, Logger, Module, Post, Query, Req, ServiceUnavailableException, type RawBodyRequest } from '@nestjs/common';
import { ModuleRef } from '@nestjs/core';
import { ApiTags } from '@nestjs/swagger';
import { and, desc, eq, gt } from 'drizzle-orm';
import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import type { Request } from 'express';
import { z } from 'zod';
import {
  FINDER_BUSINESS_TYPES, FINDER_GOALS, FINDER_RESOURCES, FIT_NOTE, capabilitiesFor, contextual, type MembershipRole, type OrgType,
} from '@collabiz/types';
import { InjectDb, type Db } from '../../db/client';
import { config } from '../../config';
import { memberships, organizations, users, waLinks, waMessages, waSessions } from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, Public, RequireOrg, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';
import { providerConnected } from '../../common/providers';
import { CollabFinderController, CollabFinderModule } from '../collab-finder/finder.controller';
import { TrustModule, TrustService } from '../trust/trust.controller';

type State = {
  step?: 'menu' | 'type' | 'goal' | 'have' | 'note' | 'results' | 'question' | 'consent';
  types?: string[]; goals?: string[]; resources?: string[]; shown?: string[];
  results?: { kind: 'program' | 'offer'; ref: string; title: string }[];
  apply?: { code: string; title: string; company: string; idx: number; answers: Record<string, string | number>; questions: { key: string; label: string; type: string; required?: boolean }[] };
  intentId?: string; runId?: string;
};
const SESSION_HOURS = 24;
const MAX_LEN = 3800;
const nums = (t: string) => [...new Set((t.match(/\d+/g) ?? []).map(Number))];
const MENU = '*COLLABIZ Collab*\n1 · Find collaborations\n2 · My applications\n3 · My trust score\n4 · Help\n\nReply with a number. Reply STOP to stop messages.';

@Injectable()
export class WhatsappService {
  constructor(@InjectDb() private db: Db, private modules: ModuleRef, private trust: TrustService, private audit: AuditService) {}
  private readonly log = new Logger('WhatsApp');
  private finder() { return this.modules.get(CollabFinderController, { strict: false }); }

  /** The member as a request context: their memberships, the linked organisation as active, no platform roles. */
  private async memberCtx(userId: string, orgId: string): Promise<RequestContext | null> {
    const [u] = await this.db.select().from(users).where(eq(users.id, userId));
    if (!u || u.status !== 'active') return null;
    const rows = await this.db.select({ organizationId: memberships.organizationId, role: memberships.role, orgType: organizations.type, orgName: organizations.displayName, v: organizations.verificationStatus, lvl: organizations.membershipLevel })
      .from(memberships).innerJoin(organizations, eq(organizations.id, memberships.organizationId)).where(and(eq(memberships.userId, userId), eq(memberships.status, 'active')));
    const active = rows.filter((r) => r.organizationId === orgId);
    if (!active.length) return null;
    const orgRoles = active.map((r) => r.role as MembershipRole).filter((r) => !['super_admin', 'unite_admin', 'compliance_officer', 'finance_admin', 'routing_officer', 'evaluator'].includes(r));
    return {
      userId: u.id, email: u.email, fullName: u.fullName, orgId, orgType: active[0].orgType as OrgType, orgRoles, platformRoles: [], caps: capabilitiesFor(orgRoles),
      memberships: rows.map((r) => ({ organizationId: r.organizationId, role: r.role as MembershipRole, orgType: r.orgType as OrgType, orgName: r.orgName })),
      mfaVerified: false, mfaRequiredButMissing: false, orgVerificationStatus: active[0].v, orgMembershipLevel: active[0].lvl, requestId: 'whatsapp',
    };
  }

  async send(phone: string, userId: string | null, text: string, simulated: boolean) {
    const msg = text.slice(0, MAX_LEN);
    if (simulated) { await this.db.insert(waMessages).values({ phone, userId, direction: 'out', body: msg, status: 'simulated' }); return; }
    if (!providerConnected('whatsapp')) { await this.db.insert(waMessages).values({ phone, userId, direction: 'out', body: msg, status: 'not_connected' }); return; }
    const c = config();
    try {
      const res = await fetch(`https://graph.facebook.com/${c.WHATSAPP_GRAPH_VERSION}/${c.WHATSAPP_PHONE_NUMBER_ID}/messages`, {
        method: 'POST', headers: { authorization: `Bearer ${c.WHATSAPP_TOKEN}`, 'content-type': 'application/json' }, signal: AbortSignal.timeout(10_000),
        body: JSON.stringify({ messaging_product: 'whatsapp', to: phone, type: 'text', text: { body: msg, preview_url: true } }),
      });
      const j = (await res.json().catch(() => ({}))) as { messages?: { id: string }[]; error?: { message?: string } };
      await this.db.insert(waMessages).values({ phone, userId, direction: 'out', body: msg, status: res.ok ? 'sent' : 'failed', providerMessageId: j.messages?.[0]?.id ?? null, error: res.ok ? null : (j.error?.message ?? `HTTP ${res.status}`).slice(0, 300) });
    } catch (e) {
      await this.db.insert(waMessages).values({ phone, userId, direction: 'out', body: msg, status: 'failed', error: String(e).slice(0, 300) });
    }
  }

  /** One inbound message → replies. Returns the replies (also sent or logged). */
  async handle(phone: string, text: string, opts: { providerId?: string; simulated?: boolean } = {}) {
    const t = text.trim().slice(0, 1000);
    if (opts.providerId) {
      const [dup] = await this.db.select({ id: waMessages.id }).from(waMessages).where(and(eq(waMessages.providerMessageId, opts.providerId), eq(waMessages.direction, 'in')));
      if (dup) return [];
    }
    const [link] = await this.db.select().from(waLinks).where(eq(waLinks.phone, phone));
    await this.db.insert(waMessages).values({ phone, userId: link?.userId ?? null, direction: 'in', body: t, providerMessageId: opts.providerId ?? null, status: 'received' });
    const replies = await this.reply(phone, t, link ?? null);
    const [after] = await this.db.select({ userId: waLinks.userId }).from(waLinks).where(eq(waLinks.phone, phone));
    for (const r of replies) await this.send(phone, after?.userId ?? null, r, !!opts.simulated);
    return replies;
  }

  private async reply(phone: string, t: string, link: typeof waLinks.$inferSelect | null): Promise<string[]> {
    const up = t.toUpperCase();
    const code = up.match(/^LINK\s+(\d{6})$/)?.[1];
    if (code) return this.linkWith(phone, code);
    if (!link) return [`Welcome to *COLLABIZ*. To use Collab on WhatsApp, sign in at ${config().WEB_BASE_URL}/profile/whatsapp and send the link code shown there from this number (for example: LINK 123456).`];
    if (up === 'STOP') {
      await this.db.update(waLinks).set({ optedOutAt: new Date(), updatedAt: new Date() }).where(eq(waLinks.id, link.id));
      await this.audit.record({ userId: link.userId, orgId: link.orgId }, { action: 'consent.whatsapp_collab_opt_out', objectType: 'user', objectId: link.userId });
      return ['You will not receive COLLABIZ messages here any more. Reply START to turn them back on.'];
    }
    if (link.optedOutAt && up !== 'START') return [];
    if (up === 'START') {
      await this.db.update(waLinks).set({ optedOutAt: null, updatedAt: new Date() }).where(eq(waLinks.id, link.id));
      return ['Welcome back.', MENU];
    }
    const ctx = await this.memberCtx(link.userId, link.orgId);
    if (!ctx) return ['Your COLLABIZ account or business membership is not active. Sign in on the web to check it.'];
    const [s] = await this.db.select().from(waSessions).where(eq(waSessions.phone, phone));
    const fresh = s && s.lastInboundAt && Date.now() - s.lastInboundAt.getTime() < SESSION_HOURS * 3600_000;
    const state: State = fresh ? (s!.state as State) : {};
    const save = async (st: State) => {
      await this.db.insert(waSessions).values({ phone, userId: link.userId, state: st, lastInboundAt: new Date() })
        .onConflictDoUpdate({ target: waSessions.phone, set: { state: st, userId: link.userId, lastInboundAt: new Date(), updatedAt: new Date() } });
    };
    try {
      const out = await this.step(ctx, up, t, state);
      await save(out.state);
      return out.replies;
    } catch (e) {
      const m = (e as { response?: { message?: string; problems?: string[] } }).response;
      await save({ ...state, step: 'menu' });
      return [`${m?.message ?? 'Something went wrong.'}${m?.problems?.length ? `\n• ${m.problems.join('\n• ')}` : ''}`, 'Reply MENU to start again.'];
    }
  }

  private async linkWith(phone: string, code: string) {
    const [l] = await this.db.select().from(waLinks).where(and(eq(waLinks.linkCode, code), gt(waLinks.linkCodeExpires, new Date())));
    if (!l) return ['That link code is not valid or has expired. Create a new one in COLLABIZ → Profile → WhatsApp.'];
    await this.db.update(waLinks).set({ phone: null, updatedAt: new Date() }).where(and(eq(waLinks.phone, phone)));
    await this.db.update(waLinks).set({ phone, linkCode: null, linkCodeExpires: null, linkedAt: new Date(), optedOutAt: null, updatedAt: new Date() }).where(eq(waLinks.id, l.id));
    await this.db.delete(waSessions).where(eq(waSessions.phone, phone));
    const [o] = await this.db.select({ name: organizations.displayName }).from(organizations).where(eq(organizations.id, l.orgId));
    await this.audit.record({ userId: l.userId, orgId: l.orgId }, { action: 'whatsapp.linked', objectType: 'user', objectId: l.userId, after: { phone: `••••${phone.slice(-4)}` } });
    return [`Linked to *${o?.name ?? 'your business'}*. You can now find collaborations, apply and track applications here.`, MENU];
  }

  private list(items: readonly { code: string; label: string }[], max = 9) {
    const shown = items.slice(0, max);
    return { shown: shown.map((x) => x.code), text: shown.map((x, i) => `${i + 1} · ${x.label}`).join('\n') };
  }
  private pick(t: string, shown: string[]) { return nums(t).map((n) => shown[n - 1]).filter(Boolean); }

  private async step(ctx: RequestContext, up: string, raw: string, st: State): Promise<{ replies: string[]; state: State }> {
    const f = this.finder();
    if (['MENU', 'HI', 'HELLO', 'HEY', 'START OVER'].includes(up)) return { replies: [MENU], state: { step: 'menu' } };
    if (!st.step) st = { step: 'menu' };
    if (st.step === 'menu' || /^(FIND|APPLICATIONS|TRUST|HELP)$/.test(up)) {
      const choice = up === 'FIND' ? '1' : up === 'APPLICATIONS' ? '2' : up === 'TRUST' ? '3' : up === 'HELP' ? '4' : up;
      if (choice === '1') {
        const l = this.list(FINDER_BUSINESS_TYPES.filter((b) => b.primary));
        return { replies: [`*1/4 What do you do?*\n${l.text}\n\nReply with one or more numbers, e.g. 2 or 2,4.`], state: { step: 'type', shown: l.shown } };
      }
      if (choice === '2') {
        const apps = await f.mine(ctx);
        if (!apps.length) return { replies: ['You have no applications yet. Reply 1 to find collaborations.'], state: { step: 'menu' } };
        return { replies: [`*My applications*\n${apps.slice(0, 10).map((a) => `• ${a.program.title} — ${a.statusLabel} (${a.code})`).join('\n')}\n\nDetails: ${config().WEB_BASE_URL}/collab`], state: { step: 'menu' } };
      }
      if (choice === '3') {
        const t = await this.trust.compute(ctx.orgId!);
        if (!t) return { replies: ['Trust score not available.'], state: { step: 'menu' } };
        return { replies: [`*Trust score: ${t.score}/100* — ${t.bandLabel}\n${t.components.filter((c) => c.max > 0 || c.points < 0).map((c) => `• ${c.label}: ${c.points}${c.max ? `/${c.max}` : ''}`).join('\n')}${t.tips.length ? `\n\n*To raise it*\n• ${t.tips.join('\n• ')}` : ''}\n\n${t.note}`], state: { step: 'menu' } };
      }
      if (choice === '4') return { replies: ['Reply 1 to find collaborations: we ask what you do, why you want to collaborate and what you have, then show programmes and offers that fit — with the reasons.\nDuring results: DETAILS 2 shows option 2, APPLY 2 applies, MENU goes back. STOP stops messages.'], state: { step: 'menu' } };
      return { replies: [MENU], state: { step: 'menu' } };
    }
    if (st.step === 'type') {
      const types = this.pick(raw, st.shown ?? []);
      if (!types.length) return { replies: ['Reply with the numbers of what you do, e.g. 2 or 2,4.'], state: st };
      const l = this.list(contextual(FINDER_GOALS, types));
      return { replies: [`*2/4 Why do you want to collaborate?*\n${l.text}\n\nReply with one or more numbers.`], state: { ...st, step: 'goal', types, shown: l.shown } };
    }
    if (st.step === 'goal') {
      const goals = this.pick(raw, st.shown ?? []);
      if (!goals.length) return { replies: ['Reply with the numbers of your goals, e.g. 1,3.'], state: st };
      const l = this.list(contextual(FINDER_RESOURCES, st.types ?? []));
      return { replies: [`*3/4 What do you have?*\n${l.text}\n\nReply with numbers, or 0 for none of these.`], state: { ...st, step: 'have', goals, shown: l.shown } };
    }
    if (st.step === 'have') {
      const resources = up === '0' ? [] : this.pick(raw, st.shown ?? []);
      if (up !== '0' && !resources.length) return { replies: ['Reply with numbers, or 0 for none.'], state: st };
      return { replies: ['*4/4 Tell us more* (optional)\nOne sentence about your business, or reply SKIP.'], state: { ...st, step: 'note', resources } };
    }
    if (st.step === 'note') {
      const note = up === 'SKIP' ? undefined : raw.slice(0, 500);
      const sel = { businessTypes: st.types ?? [], goals: st.goals ?? [], resources: st.resources ?? [], details: {}, ...(note ? { note } : {}) } as never;
      const intent = await f.saveIntent(ctx, sel);
      const r = await f.search(ctx, { intentId: intent.id });
      return this.results(r as never, { ...st, intentId: intent.id, runId: r.run.id });
    }
    if (st.step === 'results' || st.step === 'question' || st.step === 'consent') {
      const det = up.match(/^(?:DETAILS|MORE)\s+(\d+)$/), app = up.match(/^APPLY\s+(\d+)$/), notify = up.match(/^NOTIFY\s+(\d+)$/);
      if (st.step === 'results' && (det || app || notify)) {
        const item = st.results?.[Number((det ?? app ?? notify)![1]) - 1];
        if (!item) return { replies: ['That number is not in the list. Reply MENU to start again.'], state: st };
        if (item.kind === 'offer') return { replies: [`*${item.title}*\nOpen the offer to read it and apply: ${config().WEB_BASE_URL}/business-offers/${item.ref}`], state: st };
        const p = await f.one(ctx, item.ref) as unknown as { code: string; title: string; company: string; summary: string; eligibility: string; terms: string | null; benefits: string[]; statusLabel: string; accepting: boolean; kind: string; href: string; applyHref: string | null; questions: { key: string; label: string; type: string; required?: boolean }[]; documents: string[]; application?: { code: string; statusLabel: string } | null };
        if (det) return { replies: [`*${p.title}* — ${p.company}\n${p.summary}\nStatus: ${p.statusLabel}\nBenefits: ${p.benefits.join(' · ')}\nEligibility: ${p.eligibility}${p.terms ? `\nTerms: ${p.terms}` : ''}${p.documents.length ? `\nDocuments: ${p.documents.join(', ')}` : ''}\n\nReply APPLY ${det[1]} to apply.`], state: st };
        if (notify) { await f.notifyMe(ctx, p.code, { on: true }); return { replies: [`We'll tell you when ${p.title} opens.`], state: st }; }
        if (p.application) return { replies: [`You already applied: ${p.application.code} — ${p.application.statusLabel}.`], state: st };
        if (p.kind === 'module' || p.applyHref) return { replies: [`${p.title} has its own steps. Continue here: ${config().WEB_BASE_URL}${p.applyHref ?? p.href}`], state: st };
        if (!p.accepting) return { replies: [`${p.title} is not taking applications yet (${p.statusLabel}). Reply NOTIFY ${app![1]} to hear when it opens.`], state: st };
        const qs = p.questions.filter((q) => !(q.key === 'city' && ctx.orgId));
        const apply = { code: p.code, title: p.title, company: p.company, idx: 0, answers: {}, questions: qs };
        return this.nextQuestion({ ...st, apply });
      }
      if (st.step === 'question' && st.apply) {
        const q = st.apply.questions[st.apply.idx];
        if (up !== 'SKIP' || q.required) {
          if (up === 'SKIP') return { replies: [`This one is needed: ${q.label}`], state: st };
          const v = q.type === 'number' ? Number(raw.replace(/[^\d.]/g, '')) : raw.slice(0, 1000);
          if (q.type === 'number' && !Number.isFinite(v as number)) return { replies: [`Please reply with a number for: ${q.label}`], state: st };
          st.apply.answers[q.key] = v;
        }
        return this.nextQuestion({ ...st, apply: { ...st.apply, idx: st.apply.idx + 1 } });
      }
      if (st.step === 'consent' && st.apply) {
        if (up !== 'YES') return { replies: ['Application not sent. Reply MENU to start again.'], state: { step: 'menu' } };
        const a = await f.apply(ctx, { programCode: st.apply.code, answers: st.apply.answers, consent: true, submit: true, ...(st.intentId ? { intentId: st.intentId } : {}), ...(st.runId ? { runId: st.runId } : {}) } as never);
        return { replies: [`Application sent ✅\nReference *${a.code}* — ${st.apply.company} will review it. You'll see updates under "My applications" (reply 2 from the menu).`], state: { step: 'menu' } };
      }
    }
    return { replies: ["Sorry, I didn't understand that. Reply MENU for the options."], state: st.step ? st : { step: 'menu' } };
  }

  private nextQuestion(st: State): { replies: string[]; state: State } {
    const a = st.apply!;
    if (a.idx < a.questions.length) {
      const q = a.questions[a.idx];
      return { replies: [`*${a.title}* — question ${a.idx + 1} of ${a.questions.length}\n${q.label}${q.required ? '' : ' (or SKIP)'}`], state: { ...st, step: 'question' } };
    }
    return { replies: [`Reply YES to share your verified business profile and these answers with *${a.company}* and submit your application to ${a.title}. Reply NO to cancel.`], state: { ...st, step: 'consent' } };
  }

  private results(r: { programs: { code: string; title: string; fit?: string; fitLabel?: string; eligible?: boolean; actionable?: boolean; statusLabel: string; reasons?: { text: string }[] }[]; offers: { id: string; title: string; category: string; reasons: { text: string }[] }[] }, st: State) {
    const progs = r.programs.filter((p) => p.fit && p.fit !== 'none' && p.eligible).slice(0, 5);
    const offers = r.offers.slice(0, 2);
    const results = [...progs.map((p) => ({ kind: 'program' as const, ref: p.code, title: p.title })), ...offers.map((o) => ({ kind: 'offer' as const, ref: o.id, title: o.title }))];
    if (!results.length) return { replies: ['Nothing fits these choices yet. Reply 1 to try other answers, or see all options on the web: ' + `${config().WEB_BASE_URL}/collab`], state: { step: 'menu' as const } };
    const lines = [
      ...progs.map((p, i) => `*${i + 1}. ${p.title}* — ${p.fitLabel} · ${p.statusLabel}${p.reasons?.[0] ? `\n   ${p.reasons[0].text}` : ''}`),
      ...offers.map((o, i) => `*${progs.length + i + 1}. ${o.title}* — live offer · ${o.category}${o.reasons[0] ? `\n   ${o.reasons[0].text}` : ''}`),
    ];
    return { replies: [`*Your best collaborations*\n\n${lines.join('\n')}\n\nReply DETAILS 1 for more, APPLY 1 to apply, MENU for the menu.\n_${FIT_NOTE}_`], state: { ...st, step: 'results' as const, results } };
  }
}

const LinkPreviewSchema = z.object({ text: z.string().trim().min(1).max(1000) });

@ApiTags('whatsapp')
@Controller()
export class WhatsappController {
  constructor(@InjectDb() private db: Db, private wa: WhatsappService, private audit: AuditService) {}

  @Get('me/whatsapp/link')
  @RequireOrg()
  async status(@Ctx() ctx: RequestContext) {
    const [l] = await this.db.select().from(waLinks).where(eq(waLinks.userId, ctx.userId));
    const c = config();
    return {
      linked: !!l?.phone && !l.phone.startsWith('preview-'), phone: l?.phone && !l.phone.startsWith('preview-') ? `+${l.phone.slice(0, 2)} ••••• ${l.phone.slice(-4)}` : null, optedOut: !!l?.optedOutAt,
      code: l?.linkCode && l.linkCodeExpires && l.linkCodeExpires > new Date() ? l.linkCode : null, codeExpires: l?.linkCodeExpires ?? null,
      businessNumber: c.WHATSAPP_BUSINESS_NUMBER ?? null, connected: providerConnected('whatsapp'),
    };
  }

  /** One-time code (30 min) the member sends from WhatsApp as "LINK <code>" — proves they hold the number. */
  @Post('me/whatsapp/link-code')
  @RequireOrg()
  @HttpCode(200)
  async code(@Ctx() ctx: RequestContext) {
    const code = String(randomInt(100000, 1000000));
    const exp = new Date(Date.now() + 30 * 60_000);
    const [l] = await this.db.select().from(waLinks).where(eq(waLinks.userId, ctx.userId));
    if (l) await this.db.update(waLinks).set({ orgId: ctx.orgId!, linkCode: code, linkCodeExpires: exp, updatedAt: new Date() }).where(eq(waLinks.id, l.id));
    else await this.db.insert(waLinks).values({ userId: ctx.userId, orgId: ctx.orgId!, linkCode: code, linkCodeExpires: exp });
    const num = config().WHATSAPP_BUSINESS_NUMBER;
    return { code, expires: exp, businessNumber: num ?? null, waLink: num ? `https://wa.me/${num}?text=${encodeURIComponent(`LINK ${code}`)}` : null };
  }

  @Delete('me/whatsapp/link')
  @RequireOrg()
  async unlink(@Ctx() ctx: RequestContext) {
    await this.db.update(waLinks).set({ phone: null, linkCode: null, linkedAt: null, updatedAt: new Date() }).where(eq(waLinks.userId, ctx.userId));
    await this.audit.record(ctx, { action: 'whatsapp.unlinked', objectType: 'user', objectId: ctx.userId });
    return { linked: false };
  }

  /** Try the same conversation in the browser (not sent to WhatsApp). Uses a private preview number for this member. */
  @Post('me/whatsapp/preview')
  @RequireOrg()
  @HttpCode(200)
  async preview(@Ctx() ctx: RequestContext, @Body(body(LinkPreviewSchema)) b: z.infer<typeof LinkPreviewSchema>) {
    const phone = `preview-${ctx.userId.slice(0, 18)}`;
    const [l] = await this.db.select().from(waLinks).where(eq(waLinks.userId, ctx.userId));
    if (!l) await this.db.insert(waLinks).values({ userId: ctx.userId, orgId: ctx.orgId!, phone, linkedAt: new Date() });
    else if (!l.phone) await this.db.update(waLinks).set({ phone, orgId: ctx.orgId!, linkedAt: new Date(), updatedAt: new Date() }).where(eq(waLinks.id, l.id));
    const [cur] = await this.db.select().from(waLinks).where(eq(waLinks.userId, ctx.userId));
    const replies = await this.wa.handle(cur!.phone!, b.text, { simulated: true });
    return { replies };
  }

  // ---------------------------------------------------------------- Meta webhook
  @Public()
  @Get('public/whatsapp/webhook')
  verify(@Query('hub.mode') mode: string, @Query('hub.verify_token') token: string, @Query('hub.challenge') challenge: string) {
    const want = config().WHATSAPP_VERIFY_TOKEN;
    if (!want || mode !== 'subscribe' || token !== want) throw new ForbiddenException('Verification failed');
    return challenge;
  }

  @Public()
  @Post('public/whatsapp/webhook')
  @HttpCode(200)
  async inbound(@Req() req: RawBodyRequest<Request>) {
    const secret = config().WHATSAPP_APP_SECRET;
    if (!secret) throw new ServiceUnavailableException('WhatsApp is not configured');
    const sig = String(req.headers['x-hub-signature-256'] ?? '');
    const raw = req.rawBody ?? Buffer.from('');
    const want = `sha256=${createHmac('sha256', secret).update(raw).digest('hex')}`;
    if (sig.length !== want.length || !timingSafeEqual(Buffer.from(sig), Buffer.from(want))) throw new ForbiddenException('Invalid signature');
    const payload = req.body as { entry?: { changes?: { value?: { messages?: { id: string; from: string; type: string; text?: { body: string }; interactive?: { button_reply?: { title: string }; list_reply?: { title: string } }; button?: { text: string } }[] } }[] }[] };
    let handled = 0;
    for (const e of payload.entry ?? []) for (const ch of e.changes ?? []) for (const m of ch.value?.messages ?? []) {
      const text = m.text?.body ?? m.interactive?.button_reply?.title ?? m.interactive?.list_reply?.title ?? m.button?.text;
      if (!text || !/^\d{8,15}$/.test(m.from)) continue;
      await this.wa.handle(m.from, text, { providerId: m.id });
      handled++;
    }
    return { received: true, handled };
  }

  /** Message log for the signed-in member's own number (preview or linked). */
  @Get('me/whatsapp/messages')
  @RequireOrg()
  async messages(@Ctx() ctx: RequestContext) {
    const [l] = await this.db.select().from(waLinks).where(eq(waLinks.userId, ctx.userId));
    if (!l?.phone) return [];
    return (await this.db.select({ direction: waMessages.direction, body: waMessages.body, status: waMessages.status, at: waMessages.createdAt }).from(waMessages)
      .where(eq(waMessages.phone, l.phone)).orderBy(desc(waMessages.createdAt)).limit(40)).reverse();
  }
}

@Module({ imports: [CollabFinderModule, TrustModule], controllers: [WhatsappController], providers: [WhatsappService] })
export class WhatsappModule {}
