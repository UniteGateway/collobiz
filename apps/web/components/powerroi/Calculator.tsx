'use client';
/**
 * POWERROI calculator screen. Inputs on the left, results on the right; results are recalculated in the browser on every
 * change with the same engine the server uses (@collabiz/powerroi). Saving stores the inputs; the server recalculates.
 */
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useEffect, useMemo, useState } from 'react';
import {
  calculate, CALCULATORS, CHARGING_KINDS, kwh, money, parsePriceCsv, pct, summarise, tornado,
  type CalculatorType, type ChargingKind, type ChargingSource, type Issue,
} from '@collabiz/powerroi';
import { Alert, Button, Card, Checkbox, LoadingState, Segmented } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';
import { Bars, EnergyFlow, Tornado } from './Charts';
import { FIELDS, get, LEVERS, set, type Field } from './schema';

const cr = (n: number | null | undefined) => money(n, 'INR');
const fixed = (n: number | null | undefined, d = 2) => (n == null || !Number.isFinite(n) ? '—' : n.toFixed(d));
const yrs = (n: number | null | undefined) => (n == null ? 'Not within the period' : `${n.toFixed(1)} years`);
const tariff = (n: number | null | undefined) => (n == null || !Number.isFinite(n) ? '—' : `₹${n.toFixed(2)}/kWh`);

function Input({ f, value, onChange }: { f: Field; value: unknown; onChange: (v: unknown) => void }) {
  const id = `pr-${f.path}`;
  if (f.kind === 'bool') return <Checkbox label={f.label} checked={!!value} onChange={(e) => onChange(e.target.checked)} />;
  if (f.kind === 'select') return (
    <label className="cz-field" htmlFor={id}><span className="cz-label">{f.label}</span>
      <select id={id} className="cz-select" value={String(value ?? '')} onChange={(e) => onChange(f.path === 'blockHours' ? Number(e.target.value) : e.target.value)}>{f.options!.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}</select>
    </label>
  );
  if (f.kind === 'text') return <label className="cz-field" htmlFor={id}><span className="cz-label">{f.label}</span><input id={id} className="cz-input" value={String(value ?? '')} onChange={(e) => onChange(e.target.value)} /></label>;
  const isPct = f.kind === 'pct';
  const shown = value == null || value === '' ? '' : isPct ? +(Number(value) * 100).toFixed(4) : Number(value);
  return (
    <label className="cz-field" htmlFor={id}>
      <span className="cz-label">{f.label}{f.unit ? ` (${f.unit})` : isPct ? ' (%)' : f.kind === 'money' ? ' (₹)' : f.kind === 'tariff' ? ' (₹/kWh)' : ''}</span>
      <input id={id} className="cz-input" type="number" inputMode="decimal" step={f.step ?? 'any'} value={shown}
        onChange={(e) => { const raw = e.target.value; if (raw === '') return onChange(null); const n = Number(raw); if (Number.isFinite(n)) onChange(isPct ? n / 100 : n); }} />
      {f.kind === 'money' && value != null && Number(value) > 0 && <small className="cz-muted">{cr(Number(value))}</small>}
      {f.hint && <small className="cz-muted">{f.hint}</small>}
    </label>
  );
}

function ChargingEditor({ sources, onChange }: { sources: ChargingSource[]; onChange: (s: ChargingSource[]) => void }) {
  const upd = (i: number, patch: Partial<ChargingSource>) => onChange(sources.map((s, k) => (k === i ? { ...s, ...patch } : s)));
  const num = (v: string) => (v === '' ? null : Number(v));
  return (
    <div className="pr-sources">
      {sources.map((s, i) => (
        <div key={i} className="pr-source" data-source={i}>
          <div className="pr-source-head">
            <input className="cz-input" aria-label="Source name" value={s.name} onChange={(e) => upd(i, { name: e.target.value })} />
            <select className="cz-select" aria-label="Source type" value={s.kind} onChange={(e) => upd(i, { kind: e.target.value as ChargingKind })}>{Object.entries(CHARGING_KINDS).map(([v, l]) => <option key={v} value={v}>{l}</option>)}</select>
            <Button size="sm" variant="ghost" onClick={() => onChange(sources.filter((_, k) => k !== i))} disabled={sources.length === 1}>Remove</Button>
          </div>
          <div className="pr-source-grid">
            {([['tariff', 'Tariff ₹/kWh'], ['share', 'Share %'], ['availableKwhPerDay', 'Available kWh/day'], ['powerKw', 'Power kW'], ['lossPct', 'Losses %'], ['wheelingPerKwh', 'Wheeling ₹/kWh'], ['openAccessPerKwh', 'Open access ₹/kWh'], ['exchangeFeePerKwh', 'Exchange fee ₹/kWh'], ['startHour', 'From hour'], ['endHour', 'To hour']] as const).map(([k, l]) => {
              const pctField = k === 'share' || k === 'lossPct';
              const v = s[k as keyof ChargingSource] as number | null | undefined;
              return <label key={k} className="cz-field"><span className="cz-label">{l}</span><input className="cz-input" type="number" inputMode="decimal" step="any" value={v == null ? '' : pctField ? +(v * 100).toFixed(4) : v}
                onChange={(e) => { const n = num(e.target.value); upd(i, { [k]: n == null ? null : pctField ? n / 100 : n } as Partial<ChargingSource>); }} /></label>;
            })}
          </div>
        </div>
      ))}
      <Button size="sm" variant="secondary" onClick={() => onChange([...sources, { name: `Source ${sources.length + 1}`, kind: 'own_solar', tariff: 0 }])}>Add charging source</Button>
      <p className="cz-muted" style={{ fontSize: 12.5 }}>Leave every share empty to use the cheapest delivered source first. Delivered cost = (tariff + wheeling + open access + exchange fee) ÷ (1 − losses).</p>
    </div>
  );
}

function PriceEditor({ prices, blockHours, onChange }: { prices: number[]; blockHours: number; onChange: (p: number[]) => void }) {
  const n = Math.round(24 / blockHours);
  const list = Array.from({ length: n }, (_, i) => prices[i] ?? null);
  const [csv, setCsv] = useState('');
  return (
    <div className="pr-prices">
      <p className="cz-muted" style={{ fontSize: 12.5 }}>Enter your own prices (₹/kWh) or paste a CSV of exchange prices you are licensed to use. Nothing is fetched or assumed.</p>
      <div className="pr-price-grid">{list.map((p, i) => (
        <label key={i} className="pr-price"><span>{blockHours === 1 ? `${String(i).padStart(2, '0')}:00` : `${String(Math.floor(i / 4)).padStart(2, '0')}:${String((i % 4) * 15).padStart(2, '0')}`}</span>
          <input type="number" inputMode="decimal" step="any" aria-label={`Price block ${i + 1}`} value={p ?? ''} onChange={(e) => { const next = [...list.map((x) => x ?? 0)]; next[i] = Number(e.target.value || 0); onChange(next); }} /></label>
      ))}</div>
      <textarea className="cz-input" rows={3} aria-label="Paste CSV prices" placeholder="block,price (₹/kWh or ₹/MWh)" value={csv} onChange={(e) => setCsv(e.target.value)} />
      <Button size="sm" variant="secondary" disabled={!csv.trim()} onClick={() => { const r = parsePriceCsv(csv); onChange(r.prices); setCsv(''); }}>Use pasted prices</Button>
    </div>
  );
}

function Kpis({ items }: { items: [string, string, ('good' | 'bad' | null)?][] }) {
  return <div className="pr-kpis">{items.map(([l, v, tone]) => <div key={l} className="pr-kpi" data-tone={tone ?? undefined}><small>{l}</small><strong>{v}</strong></div>)}</div>;
}

function CashflowTable({ rows }: { rows: any[] }) {
  return (
    <div className="vai-scroll"><table className="vai-table pr-table">
      <thead><tr><th>Year</th><th>Energy sold</th><th>Revenue</th><th>Energy bought</th><th>Gross margin</th><th>Opex</th><th>EBITDA</th><th>Replacement</th><th>Interest</th><th>Principal</th><th>Tax</th><th>Profit after financing</th><th>Equity cash flow</th><th>DSCR</th><th>Cumulative (equity)</th></tr></thead>
      <tbody>{rows.map((r) => (
        <tr key={r.year}><td>{r.year}</td><td>{kwh(r.energySoldKwh)}</td><td>{cr(r.revenue)}</td><td>{cr(r.purchaseCost)}</td><td>{cr(r.grossMargin)}</td><td>{cr(r.opex)}</td><td>{cr(r.ebitda)}</td><td>{cr(r.replacement)}</td>
          <td>{cr(r.interest)}</td><td>{cr(r.principal)}</td><td>{cr(r.tax)}</td><td className={r.profitAfterFinancing < 0 ? 'pr-neg-t' : ''}>{cr(r.profitAfterFinancing)}</td><td className={r.equityCashflow < 0 ? 'pr-neg-t' : ''}>{cr(r.equityCashflow)}</td><td>{fixed(r.dscr)}</td><td className={r.cumulativeEquity < 0 ? 'pr-neg-t' : ''}>{cr(r.cumulativeEquity)}</td></tr>
      ))}</tbody>
    </table></div>
  );
}

function LoanTable({ loan }: { loan: any }) {
  if (!loan) return <p className="cz-muted">No loan — the project is financed entirely with equity.</p>;
  return (
    <>
      <Kpis items={[['Instalment', cr(loan.instalment)], ['Total interest', cr(loan.totalInterest)], ['Interest during construction', cr(loan.capitalisedIdc)], ['Processing fee', cr(loan.processingFee)]]} />
      <div className="vai-scroll"><table className="vai-table pr-table"><thead><tr><th>Year</th><th>Interest</th><th>Principal</th><th>Payment</th><th>Outstanding at year end</th></tr></thead>
        <tbody>{loan.byYear.map((y: any) => <tr key={y.year}><td>{y.year}</td><td>{cr(y.interest)}</td><td>{cr(y.principal)}</td><td>{cr(y.payment)}</td><td>{cr(y.closing)}</td></tr>)}</tbody></table></div>
    </>
  );
}

function Results({ type, input, r }: { type: CalculatorType; input: any; r: any }) {
  const [tab, setTab] = useState('summary');
  const cf = r.cf ?? r.developer;
  const m = cf?.metrics;
  const returns: [string, string, ('good' | 'bad' | null)?][] = m ? [['Project IRR', pct(m.projectIrr), m.projectIrr == null ? null : m.projectIrr > 0.1 ? 'good' : 'bad'], ['Equity IRR', pct(m.equityIrr)], ['NPV', cr(m.projectNpv), m.projectNpv >= 0 ? 'good' : 'bad'],
    ['Minimum DSCR', fixed(m.minDscr), m.minDscr == null ? null : m.minDscr >= 1.2 ? 'good' : 'bad'], ['Year-1 ROI', pct(m.annualRoiYear1)], ['Simple payback', yrs(m.simplePaybackYears)], ['Equity payback', yrs(m.equityPaybackYears)], ['Lifetime cash to equity', cr(m.lifetimeEquityCashflow)]] : [];
  const tabs = [{ value: 'summary', label: 'Results' }, ...(cf ? [{ value: 'cashflow', label: 'Cash flow' }, { value: 'loan', label: 'Loan' }] : []), ...(LEVERS[type] ? [{ value: 'sensitivity', label: 'Sensitivity' }] : [])];
  const sens = useMemo(() => {
    if (tab !== 'sensitivity' || !LEVERS[type]) return null;
    const run = (i: any) => ((calculate(type, i) as any).cf ?? (calculate(type, i) as any).developer)?.metrics?.equityIrr ?? null;
    return tornado(input, run, LEVERS[type]!.map((l) => ({ key: l.path, label: l.label, apply: (i: any, f: number) => set(i, l.path, (get(i, l.path) ?? 0) * f) })));
  }, [tab, type, input]);
  return (
    <div className="pr-results">
      <Segmented label="View" value={tab} onChange={setTab} options={tabs} />
      {tab === 'summary' && <>
        {(type === 'solar' || type === 'wind') && <>
          <Kpis items={[['Investment', cr(r.capex)], ['Daily generation', kwh(r.daily.generationKwh)], ['Monthly (avg)', kwh(r.monthlyAvgKwh)], ['Annual, year 1', kwh(r.generationKwh[0])], ['Lifetime generation', kwh(r.lifetimeGenerationKwh)], ['CUF on AC', pct(r.cufAcPct)],
            ['Cost / kWh without financing', tariff(r.cost.withoutFinancing)], ['Cost / kWh with financing', tariff(r.cost.withFinancing)], ['Discounted LCOE', tariff(r.cost.discountedLcoe)]]} />
          <p className="cz-muted pr-note">{r.cost.note}</p>
          <Kpis items={returns} />
          <Bars label="Annual generation after degradation (kWh)" values={r.generationKwh} labels={r.generationKwh.map((_: number, i: number) => `Y${i + 1}`)} format={kwh} tone={type === 'solar' ? 'solar' : 'wind'} />
        </>}
        {type === 'bess' && <>
          <Kpis items={[['Usable energy', kwh(r.usableKwh)], ['Duration at PCS', `${fixed(r.durationHours, 1)} h`], ['Daily discharge', kwh(r.daily.dischargeKwh)], ['Daily charging need', kwh(r.daily.chargeKwh)], ['Weighted charging tariff', tariff(r.daily.weightedChargeTariff)],
            ['Daily revenue', cr(r.daily.revenue)], ['Daily charging cost', cr(r.daily.chargingCost)], ['Daily margin', cr(r.daily.margin), r.daily.margin >= 0 ? 'good' : 'bad']]} />
          <Kpis items={[['Annual revenue', cr(r.annual.revenue)], ['Annual charging cost', cr(r.annual.chargingCost)], ['Margin before O&M', cr(r.annual.marginBeforeOm)], ['Margin after O&M', cr(r.annual.marginAfterOm), r.annual.marginAfterOm >= 0 ? 'good' : 'bad'],
            ['Annual ROI (after O&M)', pct(r.annual.roiAfterOm)], ['Simple payback (after O&M)', yrs(r.annual.simplePaybackAfterOm)], ['Break-even selling tariff', tariff(r.breakEvenSellTariff)], ['Monthly EMI', cr(cf.loan?.instalment)]]} />
          <Kpis items={returns} />
          <div className="vai-scroll"><table className="vai-table pr-table"><thead><tr><th>Charging source</th><th>kWh / day</th><th>Delivered ₹/kWh</th><th>Cost / day</th></tr></thead>
            <tbody>{r.chargingPlan.allocations.map((a: any) => <tr key={a.name}><td>{a.name} <small className="cz-muted">{CHARGING_KINDS[a.kind as ChargingKind]}</small></td><td>{kwh(a.kwh)}</td><td>{tariff(a.deliveredTariff)}</td><td>{cr(a.cost)}</td></tr>)}</tbody></table></div>
          <Bars label="Usable capacity at the start of each year (share of new)" values={r.capacityByYear.map((c: number) => c * 100)} labels={r.capacityByYear.map((_: number, i: number) => `Y${i + 1}`)} format={(n) => `${n.toFixed(0)}%`} tone="bess" />
          {!!r.replacements.length && <p className="cz-muted">Replacements: {r.replacements.map((x: any) => `year ${x.year} (${x.reason}, ${cr(x.cost)})`).join('; ')}</p>}
        </>}
        {type === 'hybrid' && <>
          <Kpis items={[['Investment', cr(r.capex)], ['Delivered energy, year 1', kwh(r.year1.deliveredKwh)], ['Delivered CUF', pct(r.deliveredCufPct), r.targetCufPct != null && r.deliveredCufPct >= r.targetCufPct ? 'good' : 'bad'], ['Target CUF', pct(r.targetCufPct)],
            ['BESS discharge', kwh(r.year1.bessDischargeKwh)], ['Battery losses', kwh(r.year1.bessLossKwh)], ['Clipped', kwh(r.year1.clippedKwh)], ['Curtailed', kwh(r.year1.curtailedKwh)], ['Grid charging cost', cr(r.year1.gridChargingCost)]]} />
          <EnergyFlow y={r.year1} fmt={kwh} />
          <Bars label="Average day: energy delivered by hour (kWh)" values={r.typicalDay.map((h: any) => h.deliveredKwh)} labels={r.typicalDay.map((h: any) => `${h.hour}h`)} format={kwh} tone="green" />
          <Kpis items={returns} />
        </>}
        {type === 'iex' && <>
          <Kpis items={[['Daily margin', cr(r.dailyMargin), r.dailyMargin > 0 ? 'good' : null], ['Monthly margin (30 days)', cr(r.monthlyMargin)], ['Annual margin (365 days)', cr(r.annualMargin)], ['Cycles a day', fixed(r.cycles)],
            ['Energy bought', kwh(r.energyBoughtKwh)], ['Energy sold', kwh(r.energySoldKwh)], ['Average buy', tariff(r.avgBuyPrice)], ['Average sell', tariff(r.avgSellPrice)], ['Break-even sell price', tariff(r.breakEvenSellPrice)], ['Minimum spread', tariff(r.minimumSpread)], ['Battery wear cost', cr(r.degradationCost)]]} />
          {!!r.blocks.length && <Bars label="Schedule: charge (red) and discharge (green), kWh per block" values={r.blocks.map((b: any) => b.dischargeKwh - b.chargeKwh)} labels={r.blocks.map((b: any) => String(b.block))} format={kwh} tone="bess" />}
          <div className="vai-scroll"><table className="vai-table pr-table"><thead><tr><th>Block</th><th>Price</th><th>Action</th><th>Charge kWh</th><th>Discharge kWh</th><th>Stored kWh</th></tr></thead>
            <tbody>{r.blocks.filter((b: any) => b.action !== 'idle').map((b: any) => <tr key={b.block}><td>{b.block}</td><td>{tariff(b.price)}</td><td>{b.action}</td><td>{fixed(b.chargeKwh, 0)}</td><td>{fixed(b.dischargeKwh, 0)}</td><td>{fixed(b.socKwh, 0)}</td></tr>)}</tbody></table></div>
        </>}
        {type === 'solar_cost' && <>
          <Kpis items={[['Cost without financing', tariff(r.costPerKwh.withoutFinancing)], ['Cost including loan interest', tariff(r.costPerKwh.withFinancing)], ['Discounted LCOE', tariff(r.costPerKwh.discountedLcoe)], ['Delivered to the battery', tariff(r.costPerKwh.deliveredToBattery)],
            ['After BESS losses', tariff(r.costPerKwh.afterBessLosses)], ['Lifetime generation', kwh(r.lifetimeGenerationKwh)], ['Loan interest', cr(r.loanInterest)], ['Solar needed for the battery', r.mwpForBess == null ? '—' : `${fixed(r.mwpForBess)} MWp`]]} />
          <p className="cz-muted pr-note">{r.note}</p>
          <Bars label="Annual generation (kWh)" values={r.generationKwh} labels={r.generationKwh.map((_: number, i: number) => `Y${i + 1}`)} format={kwh} tone="solar" />
        </>}
        {type === 'loan' && <>
          <LoanTable loan={r.schedule} />
          <div className="vai-scroll"><table className="vai-table pr-table"><thead><tr><th>Tenure</th><th>EMI</th><th>Annual debt service</th><th>Total interest</th></tr></thead>
            <tbody>{r.tenures.map((x: any) => <tr key={x.tenureYears}><td>{x.tenureYears} years</td><td>{cr(x.emi)}</td><td>{cr(x.annualDebtService)}</td><td>{cr(x.totalInterest)}</td></tr>)}</tbody></table></div>
        </>}
        {type === 'captive' && <>
          <Kpis items={[['Landed cost', tariff(r.landedCostPerKwh)], ['DISCOM tariff', tariff(input.discomTariff)], ['Saving per kWh', tariff(r.savingPerKwh), r.savingPerKwh > 0 ? 'good' : 'bad'], ['Saving, year 1', cr(r.yearly[0]?.consumerSaving)], ['Lifetime consumer saving', cr(r.lifetimeConsumerSaving)],
            ['Captive conditions (as configured)', r.eligible == null ? 'Not applicable' : r.eligible ? 'Met' : 'Not met', r.eligible === false ? 'bad' : null]]} />
          {!!r.eligibilityNotes.length && <ul className="pr-notes">{r.eligibilityNotes.map((n: string) => <li key={n}>{n}</li>)}</ul>}
          <h4>Developer returns</h4><Kpis items={returns} />
        </>}
        {type === 'boot' && <>
          <Kpis items={[['Lifetime consumer saving', cr(r.lifetimeConsumerSaving)], ['Saving before transfer, year 1', cr(r.consumer[0]?.saving)], ['Saving after transfer', cr(r.consumer[input.transferYear]?.saving)]]} />
          <h4>Developer returns to transfer</h4><Kpis items={returns} />
          <Bars label="Consumer saving by year" values={r.consumer.map((c: any) => c.saving)} labels={r.consumer.map((c: any) => `Y${c.year}`)} format={cr} tone="green" />
        </>}
        {cf && <Bars label="Cash flow to equity by year" values={cf.rows.map((x: any) => x.equityCashflow)} labels={cf.rows.map((x: any) => `Y${x.year}`)} format={cr} tone="navy" />}
      </>}
      {tab === 'cashflow' && cf && <CashflowTable rows={cf.rows} />}
      {tab === 'loan' && cf && <LoanTable loan={cf.loan} />}
      {tab === 'sensitivity' && sens && <Tornado rows={sens} format={(v) => pct(v)} label="Equity IRR sensitivity" />}
    </div>
  );
}

/** The share dialog: the member picks what may leave POWERROI; then the business-offer form opens prefilled (not saved). */
function ConvertDialog({ projectId, onClose }: { projectId: string; onClose: () => void }) {
  const router = useRouter();
  const [fields, setFields] = useState<string[]>(['type', 'capacity']);
  const all: [string, string][] = [['name', 'Project name'], ['type', 'Project type'], ['location', 'Location'], ['capacity', 'Capacity'], ['investment', 'Investment'], ['returns', 'Indicative IRR'], ['tariff', 'Tariff'], ['generation', 'Annual energy']];
  const go = useMutation(async () => {
    const r = await api.post<{ prefill: Record<string, string> }>(`/powerroi/projects/${projectId}/share`, { purpose: 'business_offer', fields, confirm: true });
    router.push(`/business-offers/new?${new URLSearchParams(r.prefill).toString()}`);
    return r;
  });
  return (
    <div className="pr-dialog" role="dialog" aria-modal="true" aria-label="Convert to Business Opportunity">
      <Card title="Convert to Business Opportunity">
        <p>Choose what to share. Nothing is published now: a draft business offer opens for you to review, and COLLABIZ checks every offer before it goes live.</p>
        <div className="pr-checks">{all.map(([k, l]) => <Checkbox key={k} label={l} checked={fields.includes(k)} onChange={(e) => setFields(e.target.checked ? [...fields, k] : fields.filter((x) => x !== k))} />)}</div>
        {go.error && <Alert tone="danger">{go.error}</Alert>}
        <div className="cz-row" style={{ gap: 8 }}><Button onClick={() => void go.run()} loading={go.pending} disabled={!fields.length}>Share these and open the draft</Button><Button variant="ghost" onClick={onClose}>Cancel</Button></div>
      </Card>
    </div>
  );
}

export function PowerroiCalculator({ type, projectId }: { type: CalculatorType; projectId?: string }) {
  const meta = CALCULATORS.find((c) => c.type === type)!;
  const cat = useQuery<{ calculators: { type: CalculatorType; defaults: unknown }[]; formulaVersion: string }>('/powerroi/calculators');
  const proj = useQuery<{ project: { id: string; name: string; mine: boolean; sharedWithOrg: boolean; location: string | null; state: string | null }; input: unknown; scenarios: { name: string; summary: Record<string, number | null> }[]; reports: { kind: string; createdAt: string }[] }>(projectId ? `/powerroi/projects/${projectId}` : null);
  const [input, setInput] = useState<any>(null);
  const [name, setName] = useState('');
  const [shared, setShared] = useState(false);
  const [convert, setConvert] = useState(false);
  const [savedId, setSavedId] = useState<string | undefined>(projectId);
  useEffect(() => {
    if (input) return;
    if (projectId && proj.data) { setInput(proj.data.input); setName(proj.data.project.name); setShared(proj.data.project.sharedWithOrg); }
    else if (!projectId && cat.data) { const d = structuredClone(cat.data.calculators.find((c) => c.type === type)?.defaults) as any; if (type === 'iex' && !d.prices?.length) d.prices = Array(24).fill(0); setInput(d); setName(d?.projectName ?? meta.name); }
  }, [cat.data, proj.data, projectId, type, input, meta.name]);
  const result = useMemo(() => { if (!input) return null; try { return calculate(type, input) as any; } catch (e) { return { error: e instanceof Error ? e.message : String(e) }; } }, [type, input]);
  const save = useMutation(async () => {
    const payload = { name: name || meta.name, type, input, sharedWithOrg: shared, location: input?.location || undefined, state: input?.state || undefined, currency: input?.currency || 'INR' };
    const r = savedId ? await api.request<{ id: string }>('PATCH', `/powerroi/projects/${savedId}`, payload) : await api.post<{ id: string }>('/powerroi/projects', payload);
    setSavedId(r.id); return r;
  });
  const excel = useMutation(async () => {
    const x = await api.request<{ fileName: string; mime: string; base64: string }>('GET', `/powerroi/projects/${savedId}/export.xlsx`);
    const bin = Uint8Array.from(atob(x.base64), (c) => c.charCodeAt(0));
    const url = URL.createObjectURL(new Blob([bin], { type: x.mime })); const a = document.createElement('a'); a.href = url; a.download = x.fileName; a.click(); URL.revokeObjectURL(url);
    return x;
  });
  if (cat.error) return <ApiErrorView error={cat.error} onRetry={cat.reload} />;
  if (proj.error) return <ApiErrorView error={proj.error} onRetry={proj.reload} />;
  if (!input || !result) return <LoadingState />;
  const issues: Issue[] = result.issues ?? [];
  const sections = [...new Set(FIELDS[type].map((f) => f.section))];
  const canEdit = !projectId || proj.data?.project.mine;
  const summary = result.error ? null : summarise(type, input, result);
  return (
    <div className={`pr-calc pr-accent-${meta.accent}`} data-calculator={type}>
      <div className="pr-calc-head">
        <div><span className="pr-eyebrow">POWERROI · {meta.name}</span><h1>{name || meta.name}</h1><p className="cz-muted">{meta.summary}. Indicative model — confirm with actual project data before investor or lender use.</p></div>
        <div className="pr-actions">
          <input className="cz-input" aria-label="Project name" value={name} onChange={(e) => setName(e.target.value)} disabled={!canEdit} />
          <Checkbox label="Share with my organisation" checked={shared} onChange={(e) => setShared(e.target.checked)} disabled={!canEdit} />
          <Button onClick={() => void save.run()} loading={save.pending} disabled={!canEdit}>{savedId ? 'Save changes' : 'Save project'}</Button>
          {savedId && <><Button variant="secondary" onClick={() => void excel.run()} loading={excel.pending}>Excel</Button>
            <Link className="cz-btn cz-btn-secondary" href={`/powerroi/projects/${savedId}/report`}>Report / DPR</Link>
            {canEdit && <Button variant="accent" onClick={() => setConvert(true)}>Convert to Business Opportunity</Button>}</>}
        </div>
      </div>
      {save.error && <Alert tone="danger">{save.error}</Alert>}
      {save.data && !save.pending && <Alert tone="success">Saved. The server recalculated the results with formula version {cat.data?.formulaVersion}.</Alert>}
      {excel.error && <Alert tone="danger">{excel.error}</Alert>}
      {issues.length > 0 && <div className="pr-issues">{issues.map((i, k) => <Alert key={k} tone={i.severity === 'error' ? 'danger' : 'warning'}>{i.message}</Alert>)}</div>}
      <div className="pr-calc-body">
        <form className="pr-inputs" onSubmit={(e) => e.preventDefault()} aria-label="Inputs">
          {sections.map((s) => (
            <details key={s} open={['Project', 'Plant', 'Battery', 'Solar', 'Loan', 'Model', 'Market', 'Consumer', 'Revenue'].includes(s)} className="pr-section">
              <summary>{s}</summary>
              <div className="pr-fields">{FIELDS[type].filter((f) => f.section === s).map((f) => <Input key={f.path} f={f} value={get(input, f.path)} onChange={(v) => setInput(set(input, f.path, v))} />)}</div>
            </details>
          ))}
          {type === 'bess' && <details open className="pr-section"><summary>Charging sources</summary><ChargingEditor sources={input.charging} onChange={(s) => setInput({ ...input, charging: s })} /></details>}
          {type === 'iex' && <details open className="pr-section"><summary>Prices</summary><PriceEditor prices={input.prices} blockHours={input.blockHours} onChange={(p) => setInput({ ...input, prices: p })} /></details>}
          {type === 'hybrid' && <details className="pr-section"><summary>Monthly solar factors</summary>
            <div className="pr-price-grid">{(input.solarMonthly as number[]).map((v, i) => <label key={i} className="pr-price"><span>{['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][i]}</span><input type="number" step="0.05" value={v} onChange={(e) => { const a = [...input.solarMonthly]; a[i] = Number(e.target.value || 0); setInput({ ...input, solarMonthly: a }); }} /></label>)}</div>
            <p className="cz-muted" style={{ fontSize: 12.5 }}>1 = the average day. Use site data for seasonality; the default assumes none.</p></details>}
        </form>
        <section className="pr-output" aria-label="Results">
          {result.error ? <Alert tone="danger">These inputs cannot be calculated: {result.error}</Alert> : <Results type={type} input={input} r={result} />}
          {summary && savedId && (
            <Card title="Next steps on COLLABIZ">
              <div className="pr-links">
                <Link href="/collab">Find EPC contractors, suppliers and partners (Smart Collab Finder)</Link>
                <Link href="/teams/new?kind=consortium">Form a project consortium</Link>
                <Link href="/discover?category=investment">Investment and financing opportunities</Link>
                <Link href="/powerroi/compare">Compare with your other projects</Link>
              </div>
            </Card>
          )}
        </section>
      </div>
      {convert && savedId && <ConvertDialog projectId={savedId} onClose={() => setConvert(false)} />}
    </div>
  );
}
