/**
 * POWERROI — Calculate. Compare. Invest. (tested in test/powerroi.e2e.ts)
 *
 * The calculation engine is @collabiz/powerroi (pure TypeScript, no AI). This module adds: defaults managed by Unite
 * administrators, saved projects with scenarios, comparison, Excel export with editable assumptions and live formulas,
 * report history, and an approval record before anything about a project is shared on COLLABIZ.
 * Access: a project is visible to its creator, and to the creator's organisation only when shared with it.
 */
import { BadRequestException, Body, Controller, ForbiddenException, Get, HttpCode, Injectable, Module, NotFoundException, Param, ParseUUIDPipe, Patch, Post, Put, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { and, desc, eq, inArray, isNull, or } from 'drizzle-orm';
import ExcelJS from 'exceljs';
import { z } from 'zod';
import { calculate, CALCULATORS, compare, DEFAULT_INPUTS, FORMULA_VERSION, summarise, type CalculatorType } from '@collabiz/powerroi';
import { InjectDb, type Db } from '../../db/client';
import { powerroiAssumptions, powerroiComparisons, powerroiProjects, powerroiReports, powerroiScenarios, powerroiShares } from '../../db/schema';
import { body } from '../../common/http';
import { Ctx, type RequestContext } from '../../common/context';
import { AuditService } from '../../common/audit.service';

const TYPES = CALCULATORS.map((c) => c.type) as unknown as [CalculatorType, ...CalculatorType[]];
const staff = (ctx: RequestContext) => ctx.platformRoles.some((r) => r === 'super_admin' || r === 'unite_admin');
const isObj = (v: unknown): v is Record<string, unknown> => !!v && typeof v === 'object' && !Array.isArray(v);
/** Deep merge used for admin defaults: arrays and primitives replace, objects merge. */
function merge<T>(base: T, over: unknown): T {
  if (!isObj(base) || !isObj(over)) return (over === undefined ? base : (over as T));
  const out: Record<string, unknown> = { ...base };
  for (const [k, v] of Object.entries(over)) out[k] = k in out && isObj(out[k]) && isObj(v) ? merge(out[k], v) : v;
  return out as T;
}
const Inputs = z.record(z.string(), z.unknown()).refine((v) => JSON.stringify(v).length < 200_000, 'Inputs are too large');
const Calc = z.object({ type: z.enum(TYPES), input: Inputs });
const ProjectBody = z.object({ name: z.string().trim().min(2).max(140), type: z.enum(TYPES), input: Inputs, sharedWithOrg: z.boolean().default(false),
  country: z.string().trim().max(60).optional(), state: z.string().trim().max(60).optional(), location: z.string().trim().max(140).optional(), currency: z.string().trim().length(3).default('INR') });
const ScenarioBody = z.object({ name: z.string().trim().min(2).max(40), input: Inputs });
const ShareBody = z.object({ purpose: z.enum(['business_offer', 'investor_proposal', 'find_partners']), fields: z.array(z.enum(['name', 'type', 'location', 'capacity', 'investment', 'returns', 'tariff', 'generation'])).min(1), confirm: z.literal(true) });

@Injectable()
export class PowerroiService {
  constructor(@InjectDb() private db: Db) {}
  async defaults(type: CalculatorType) {
    const [row] = await this.db.select().from(powerroiAssumptions).where(eq(powerroiAssumptions.type, type));
    return merge(structuredClone(DEFAULT_INPUTS[type]), row?.inputs);
  }
  /** Runs the engine with inputs merged over the defaults (so a partial input never breaks a model). */
  async run(type: CalculatorType, input: Record<string, unknown>) {
    const full = merge(await this.defaults(type), input) as Record<string, unknown>;
    let result: unknown;
    try { result = calculate(type, full); } catch (e) { throw new BadRequestException(`These inputs cannot be calculated: ${e instanceof Error ? e.message : String(e)}`); }
    const issues = (result as { issues?: { severity: string }[] })?.issues ?? [];
    return { type, input: full, result, summary: summarise(type, full, result), issues, formulaVersion: FORMULA_VERSION };
  }
  where(ctx: RequestContext) {
    return and(isNull(powerroiProjects.archivedAt), or(eq(powerroiProjects.userId, ctx.userId), ctx.orgId ? and(eq(powerroiProjects.orgId, ctx.orgId), eq(powerroiProjects.sharedWithOrg, true)) : undefined));
  }
  async load(ctx: RequestContext, id: string, write = false) {
    const [p] = await this.db.select().from(powerroiProjects).where(and(eq(powerroiProjects.id, id), this.where(ctx)));
    if (!p) throw new NotFoundException('Project not found');
    if (write && p.userId !== ctx.userId) throw new ForbiddenException('Only the person who created this project can change it');
    return p;
  }
}

@ApiTags('powerroi')
@Controller()
export class PowerroiController {
  constructor(@InjectDb() private db: Db, private svc: PowerroiService, private audit: AuditService) {}

  @Get('powerroi/calculators')
  async calculators() {
    return { formulaVersion: FORMULA_VERSION, calculators: await Promise.all(CALCULATORS.map(async (c) => ({ ...c, defaults: await this.svc.defaults(c.type) }))) };
  }

  /** Stateless calculation (the web app also runs the engine locally for instant results; this is the server of record). */
  @Post('powerroi/calculate')
  @HttpCode(200)
  calc(@Body(body(Calc)) b: z.infer<typeof Calc>) { return this.svc.run(b.type, b.input); }

  @Get('powerroi/projects')
  async list(@Ctx() ctx: RequestContext, @Query('type') type?: string) {
    const rows = await this.db.select().from(powerroiProjects).where(and(this.svc.where(ctx), type && TYPES.includes(type as CalculatorType) ? eq(powerroiProjects.type, type) : undefined)).orderBy(desc(powerroiProjects.updatedAt)).limit(200);
    return rows.map((p) => ({ ...p, mine: p.userId === ctx.userId }));
  }

  @Post('powerroi/projects')
  @HttpCode(201)
  async create(@Ctx() ctx: RequestContext, @Body(body(ProjectBody)) b: z.infer<typeof ProjectBody>) {
    const r = await this.svc.run(b.type, b.input);
    const [p] = await this.db.insert(powerroiProjects).values({ orgId: ctx.orgId ?? null, userId: ctx.userId, name: b.name, type: b.type, sharedWithOrg: b.sharedWithOrg && !!ctx.orgId,
      country: b.country, state: b.state, location: b.location, currency: b.currency, inputs: r.input, summary: r.summary, formulaVersion: FORMULA_VERSION }).returning();
    await this.audit.record(ctx, { action: 'powerroi.project_created', objectType: 'powerroi_project', objectId: p.id, after: { type: b.type, name: b.name } });
    return { ...p, ...r };
  }

  @Get('powerroi/projects/:id')
  async one(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    const p = await this.svc.load(ctx, id);
    const r = await this.svc.run(p.type as CalculatorType, p.inputs);
    const [scenarios, reports] = await Promise.all([
      this.db.select().from(powerroiScenarios).where(eq(powerroiScenarios.projectId, id)).orderBy(powerroiScenarios.name),
      this.db.select().from(powerroiReports).where(eq(powerroiReports.projectId, id)).orderBy(desc(powerroiReports.createdAt)).limit(20),
    ]);
    return { project: { ...p, mine: p.userId === ctx.userId }, ...r, scenarios, reports };
  }

  @Patch('powerroi/projects/:id')
  async update(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(ProjectBody.partial())) b: Partial<z.infer<typeof ProjectBody>>) {
    const p = await this.svc.load(ctx, id, true);
    const type = (b.type ?? p.type) as CalculatorType;
    const r = await this.svc.run(type, b.input ?? p.inputs);
    const [u] = await this.db.update(powerroiProjects).set({ name: b.name ?? p.name, type, sharedWithOrg: b.sharedWithOrg != null ? b.sharedWithOrg && !!p.orgId : p.sharedWithOrg,
      country: b.country ?? p.country, state: b.state ?? p.state, location: b.location ?? p.location, currency: b.currency ?? p.currency, inputs: r.input, summary: r.summary, formulaVersion: FORMULA_VERSION, updatedAt: new Date() })
      .where(eq(powerroiProjects.id, id)).returning();
    await this.audit.record(ctx, { action: 'powerroi.project_updated', objectType: 'powerroi_project', objectId: id, before: { summary: p.summary }, after: { summary: r.summary } });
    return { ...u, ...r };
  }

  @Post('powerroi/projects/:id/archive')
  @HttpCode(200)
  async archive(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string) {
    await this.svc.load(ctx, id, true);
    await this.db.update(powerroiProjects).set({ archivedAt: new Date() }).where(eq(powerroiProjects.id, id));
    await this.audit.record(ctx, { action: 'powerroi.project_archived', objectType: 'powerroi_project', objectId: id });
    return { archived: true };
  }

  @Put('powerroi/projects/:id/scenarios')
  async scenario(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(ScenarioBody)) b: z.infer<typeof ScenarioBody>) {
    const p = await this.svc.load(ctx, id, true);
    const r = await this.svc.run(p.type as CalculatorType, b.input);
    const [s] = await this.db.insert(powerroiScenarios).values({ projectId: id, name: b.name, inputs: r.input, summary: r.summary, createdBy: ctx.userId })
      .onConflictDoUpdate({ target: [powerroiScenarios.projectId, powerroiScenarios.name], set: { inputs: r.input, summary: r.summary, updatedAt: new Date() } }).returning();
    return s;
  }

  /** Side-by-side comparison of saved projects; best value per metric highlighted. */
  @Post('powerroi/compare')
  @HttpCode(200)
  async compare(@Ctx() ctx: RequestContext, @Body(body(z.object({ projectIds: z.array(z.string().uuid()).min(2).max(8), save: z.string().trim().max(80).optional() }))) b: { projectIds: string[]; save?: string }) {
    const rows = await this.db.select().from(powerroiProjects).where(and(inArray(powerroiProjects.id, b.projectIds), this.svc.where(ctx)));
    if (rows.length !== new Set(b.projectIds).size) throw new NotFoundException('One or more projects were not found');
    const fresh = await Promise.all(rows.map(async (p) => ({ id: p.id, name: p.name, type: p.type, values: (await this.svc.run(p.type as CalculatorType, p.inputs)).summary })));
    if (b.save) await this.db.insert(powerroiComparisons).values({ userId: ctx.userId, orgId: ctx.orgId ?? null, name: b.save, projectIds: b.projectIds });
    return compare(fresh);
  }

  /** Excel: an Assumptions sheet you can edit, and a Cash flow sheet whose revenue, EBITDA and cash flows are live formulas. */
  @Get('powerroi/projects/:id/export.xlsx')
  async excel(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Query('branding') branding = 'collabiz') {
    const p = await this.svc.load(ctx, id);
    const r = await this.svc.run(p.type as CalculatorType, p.inputs);
    const wb = new ExcelJS.Workbook(); wb.creator = 'POWERROI by COLLABIZ'; wb.created = new Date();
    const brand = branding === 'unite_solar' ? 'Unite Solar' : branding === 'own' ? (p.name) : 'COLLABIZ';
    const a = wb.addWorksheet('Assumptions');
    a.columns = [{ header: 'Assumption', key: 'k', width: 46 }, { header: 'Value', key: 'v', width: 22 }];
    a.addRow({ k: `POWERROI — ${p.name} (${brand})`, v: '' }); a.addRow({ k: 'Formula version', v: FORMULA_VERSION }); a.addRow({ k: 'Indicative model — confirm with actual project data before investor or lender use', v: '' });
    const flat: [string, unknown][] = [];
    const walk = (o: unknown, pre = '') => { if (isObj(o)) for (const [k, v] of Object.entries(o)) walk(v, pre ? `${pre}.${k}` : k); else if (!Array.isArray(o)) flat.push([pre, o]); };
    walk(r.input);
    const cellOf: Record<string, string> = {};
    for (const [k, v] of flat) { const row = a.addRow({ k, v: v as ExcelJS.CellValue }); cellOf[k] = `Assumptions!$B$${row.number}`; }
    const rows: Record<string, number>[] | undefined = (r.result as { cf?: { rows: Record<string, number>[] } })?.cf?.rows ?? (r.result as { developer?: { rows: Record<string, number>[] } })?.developer?.rows;
    if (rows?.length) {
      const c = wb.addWorksheet('Cash flow');
      c.columns = ['Year', 'Energy sold (kWh)', 'Tariff (₹/kWh)', 'Revenue', 'Energy purchased', 'O&M and other opex', 'EBITDA', 'Replacement', 'Interest', 'Principal', 'Tax', 'Equity cash flow', 'DSCR'].map((h) => ({ header: h, width: 16 }));
      const tariffKey = ['ppaTariff', 'sellTariff', 'tariff'].find((k) => cellOf[k]);
      const escKey = ['tariffEscalationPct', 'sellTariffEscalationPct'].find((k) => cellOf[k]);
      const cfm = (r.result as any).cf ?? (r.result as any).developer;
      c.addRow([0, null, null, null, null, null, null, null, null, null, null, -cfm.equity, null]); // year 0: equity invested
      rows.forEach((y, i) => {
        const n = i + 3;
        const row = c.addRow([y.year, y.energySoldKwh, null, null, y.purchaseCost, y.opex, null, y.replacement, y.interest, y.principal, y.tax, null, null]);
        // Tariff and revenue are formulas on the editable assumptions where the calculator has a per-kWh tariff.
        if (tariffKey) {
          row.getCell(3).value = { formula: `${cellOf[tariffKey]}*(1+${escKey ? cellOf[escKey] : 0})^(A${n}-1)`, result: y.energySoldKwh ? y.revenue / y.energySoldKwh : 0 };
          row.getCell(4).value = { formula: `B${n}*C${n}`, result: y.revenue };
        } else row.getCell(4).value = y.revenue;
        row.getCell(7).value = { formula: `D${n}-E${n}-F${n}`, result: y.ebitda };
        row.getCell(12).value = { formula: `G${n}-H${n}-I${n}-J${n}-K${n}`, result: y.equityCashflow };
        row.getCell(13).value = { formula: `IF((I${n}+J${n})>0,(G${n}-K${n}-H${n})/(I${n}+J${n}),"")`, result: y.dscr ?? '' };
      });
      const last = rows.length + 2;
      const s = wb.addWorksheet('Returns');
      const cf = cfm;
      s.addRow(['Equity invested', cf.equity]); s.addRow(['Debt', cf.debt]);
      s.addRow(['Equity IRR (live formula)', { formula: `IRR('Cash flow'!L2:L${last})`, result: cf.metrics.equityIrr ?? 0 }]);
      s.addRow(['Equity IRR (engine)', cf.metrics.equityIrr ?? 'n/a']); s.addRow(['Project IRR (engine)', cf.metrics.projectIrr ?? 'n/a']); s.addRow(['Project NPV (engine)', cf.metrics.projectNpv]);
      s.addRow(['Note', 'Change values on the Assumptions sheet: tariff-driven rows recalculate. Energy, O&M and loan rows are values from the engine.']);
    }
    const buf = Buffer.from(await wb.xlsx.writeBuffer());
    await this.db.insert(powerroiReports).values({ projectId: id, kind: 'xlsx', branding, formulaVersion: FORMULA_VERSION, createdBy: ctx.userId });
    return { fileName: `${p.name.replace(/[^\w.-]+/g, '_')}-POWERROI.xlsx`, mime: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', base64: buf.toString('base64') };
  }

  /** Records a printed report (PDF / DPR / investor proposal) in the project's history. */
  @Post('powerroi/projects/:id/reports')
  @HttpCode(201)
  async report(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(z.object({ kind: z.enum(['pdf', 'dpr', 'investor_proposal']), branding: z.enum(['collabiz', 'unite_solar', 'own']).default('collabiz') }))) b: { kind: string; branding: string }) {
    await this.svc.load(ctx, id);
    const [rep] = await this.db.insert(powerroiReports).values({ projectId: id, kind: b.kind, branding: b.branding, formulaVersion: FORMULA_VERSION, createdBy: ctx.userId }).returning();
    return rep;
  }

  /** The member chooses what to share before a project becomes a business offer or proposal; nothing is shared otherwise. */
  @Post('powerroi/projects/:id/share')
  @HttpCode(201)
  async share(@Ctx() ctx: RequestContext, @Param('id', ParseUUIDPipe) id: string, @Body(body(ShareBody)) b: z.infer<typeof ShareBody>) {
    const p = await this.svc.load(ctx, id, true);
    const [s] = await this.db.insert(powerroiShares).values({ projectId: id, purpose: b.purpose, fields: b.fields, approvedBy: ctx.userId }).returning();
    await this.audit.record(ctx, { action: 'powerroi.share_approved', objectType: 'powerroi_project', objectId: id, after: { purpose: b.purpose, fields: b.fields } });
    const sm = p.summary as Record<string, number | null>;
    const has = (f: string) => b.fields.includes(f as never);
    const cap = (p.inputs as any).dcMwp ?? (p.inputs as any).capacityMw ?? (p.inputs as any).solarMwp ?? (p.inputs as any).usableMwh;
    const lines = [
      has('type') ? `Project type: ${CALCULATORS.find((c) => c.type === p.type)?.name}` : null,
      has('location') && (p.location || p.state) ? `Location: ${[p.location, p.state, p.country].filter(Boolean).join(', ')}` : null,
      has('capacity') && cap ? `Capacity: ${cap} ${p.type === 'bess' ? 'MWh usable' : 'MW'}` : null,
      has('investment') && sm.investment ? `Investment: about ₹${(sm.investment / 1e7).toFixed(2)} crore` : null,
      has('returns') && sm.projectIrr != null ? `Indicative project IRR: ${(sm.projectIrr * 100).toFixed(1)}% (POWERROI model, to be confirmed)` : null,
      has('tariff') && sm.sellingPrice ? `Tariff assumed: ₹${sm.sellingPrice}/kWh` : null,
      has('generation') && sm.annualDeliveredKwh ? `Annual energy: ${(sm.annualDeliveredKwh / 1e6).toFixed(2)} million kWh` : null,
    ].filter(Boolean);
    const title = has('name') ? p.name : `${CALCULATORS.find((c) => c.type === p.type)?.name ?? 'Renewable energy'} project`;
    return { share: s, prefill: { side: 'seeking', category: 'strategic_partnership', sector: 'solar', title: title.slice(0, 140), summary: [`Seeking partners for a renewable energy project.`, ...lines].join('\n').slice(0, 2000),
      value: has('investment') && sm.investment ? String(Math.round(sm.investment)) : '', city: has('location') ? p.location ?? '' : '' } };
  }

  // ---- administrators: default financial assumptions
  @Get('admin/powerroi/assumptions')
  async assumptions(@Ctx() ctx: RequestContext) {
    if (!staff(ctx)) throw new ForbiddenException('Unite administrators only');
    const rows = await this.db.select().from(powerroiAssumptions);
    return CALCULATORS.map((c) => ({ ...c, engineDefaults: DEFAULT_INPUTS[c.type], override: rows.find((r) => r.type === c.type) ?? null }));
  }
  @Put('admin/powerroi/assumptions/:type')
  async setAssumptions(@Ctx() ctx: RequestContext, @Param('type') type: string, @Body(body(z.object({ inputs: Inputs, note: z.string().trim().max(500).optional() }))) b: { inputs: Record<string, unknown>; note?: string }) {
    if (!staff(ctx)) throw new ForbiddenException('Unite administrators only');
    if (!TYPES.includes(type as CalculatorType)) throw new NotFoundException('Unknown calculator');
    await this.svc.run(type as CalculatorType, b.inputs); // must calculate
    const [row] = await this.db.insert(powerroiAssumptions).values({ type, inputs: b.inputs, note: b.note ?? null, updatedBy: ctx.userId })
      .onConflictDoUpdate({ target: powerroiAssumptions.type, set: { inputs: b.inputs, note: b.note ?? null, updatedBy: ctx.userId, updatedAt: new Date() } }).returning();
    await this.audit.record(ctx, { action: 'powerroi.assumptions_updated', objectType: 'powerroi_assumptions', objectId: type, after: b.inputs });
    return row;
  }
}

@Module({ controllers: [PowerroiController], providers: [PowerroiService] })
export class PowerroiModule {}
