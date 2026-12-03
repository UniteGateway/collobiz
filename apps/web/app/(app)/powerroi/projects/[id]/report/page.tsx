'use client';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { useState } from 'react';
import { CALCULATORS, kwh, money, pct } from '@collabiz/powerroi';
import { Button, LoadingState, Segmented } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';

/**
 * Print-ready A4 report: project report, DPR outline or investor proposal. "Print / Save as PDF" uses the browser's
 * PDF output (the same approach as other COLLABIZ documents). Every figure is recalculated from the saved inputs.
 */
export default function PowerroiReport() {
  const { id } = useParams<{ id: string }>();
  const q = useQuery<any>(`/powerroi/projects/${id}`);
  const [kind, setKind] = useState<'pdf' | 'dpr' | 'investor_proposal'>('pdf');
  const [brand, setBrand] = useState<'collabiz' | 'unite_solar' | 'own'>('collabiz');
  const [land, setLand] = useState(false);
  if (q.error) return <ApiErrorView error={q.error} onRetry={q.reload} />;
  if (!q.data) return <LoadingState />;
  const { project, input, result, summary, formulaVersion, scenarios } = q.data;
  const meta = CALCULATORS.find((c) => c.type === project.type)!;
  const cf = result.cf ?? result.developer;
  const title = kind === 'dpr' ? 'Detailed Project Report (outline)' : kind === 'investor_proposal' ? 'Investor proposal' : 'Project financial report';
  const brandName = brand === 'unite_solar' ? 'Unite Solar' : brand === 'own' ? 'Prepared by the project owner' : 'COLLABIZ';
  const flat: [string, unknown][] = [];
  const walk = (o: any, pre = '') => { if (o && typeof o === 'object' && !Array.isArray(o)) for (const [k, v] of Object.entries(o)) walk(v, pre ? `${pre}.${k}` : k); else if (!Array.isArray(o)) flat.push([pre, o]); };
  walk(input);
  const print = async () => { await api.post(`/powerroi/projects/${id}/reports`, { kind, branding: brand }).catch(() => undefined); window.print(); };
  return (
    <div className={`pr-report ${land ? 'pr-landscape' : ''}`}>
      <div className="pr-report-tools cz-noprint">
        <Link href={`/powerroi/projects/${id}`}>← Back to the calculator</Link>
        <Segmented label="Document" value={kind} onChange={(v) => setKind(v as typeof kind)} options={[{ value: 'pdf', label: 'Report' }, { value: 'dpr', label: 'DPR outline' }, { value: 'investor_proposal', label: 'Investor proposal' }]} />
        <Segmented label="Branding" value={brand} onChange={(v) => setBrand(v as typeof brand)} options={[{ value: 'collabiz', label: 'COLLABIZ' }, { value: 'unite_solar', label: 'Unite Solar' }, { value: 'own', label: 'My company' }]} />
        <Segmented label="Page" value={land ? 'l' : 'p'} onChange={(v) => setLand(v === 'l')} options={[{ value: 'p', label: 'A4 portrait' }, { value: 'l', label: 'A4 landscape' }]} />
        <Button onClick={() => void print()}>Print / Save as PDF</Button>
      </div>
      <article className="pr-doc">
        <header className="pr-doc-head"><div><strong className="pr-doc-brand">{brandName}</strong><span>POWERROI · Calculate. Compare. Invest.</span></div><div><h1>{project.name}</h1><p>{title} · {meta.name} · {new Date().toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' })}</p></div></header>
        <section><h2>Executive summary</h2>
          <table className="pr-doc-table"><tbody>
            <tr><td>Investment</td><td>{money(summary.investment)}</td><td>Project IRR</td><td>{pct(summary.projectIrr)}</td></tr>
            <tr><td>Equity IRR</td><td>{pct(summary.equityIrr)}</td><td>NPV</td><td>{money(summary.npv)}</td></tr>
            <tr><td>Minimum DSCR</td><td>{summary.minDscr?.toFixed(2) ?? '—'}</td><td>Payback</td><td>{summary.paybackYears != null ? `${summary.paybackYears.toFixed(1)} years` : '—'}</td></tr>
            <tr><td>Annual energy (year 1)</td><td>{summary.annualDeliveredKwh != null ? kwh(summary.annualDeliveredKwh) : '—'}</td><td>Year-1 EBITDA</td><td>{money(summary.ebitda)}</td></tr>
          </tbody></table>
          {project.location && <p>Location: {[project.location, project.state, project.country].filter(Boolean).join(', ')}</p>}
        </section>
        {kind === 'dpr' && <section><h2>DPR contents</h2><ol className="pr-doc-list"><li>Project background and site</li><li>Technical design: capacity, technology, energy yield (section 4)</li><li>Grid connectivity and evacuation</li><li>Statutory approvals and clearances</li><li>Project cost and means of finance (sections 3 and 5)</li><li>Financial analysis: cash flows, IRR, DSCR, sensitivity (sections 5–7)</li><li>Implementation schedule</li><li>Operations and maintenance</li><li>Risks and mitigation (section 8)</li></ol><p className="pr-doc-small">Sections marked with a number are filled from this model; the others need your site, engineering and approval documents.</p></section>}
        {kind === 'investor_proposal' && <section><h2>The opportunity</h2><p>{meta.summary}. The figures below come from the POWERROI model with the assumptions listed; they are indicative and must be confirmed with actual project data, lender criteria and equipment quotations before any investment decision.</p></section>}
        <section><h2>Assumptions</h2><table className="pr-doc-table pr-doc-small"><tbody>{flat.map(([k, v]) => <tr key={k}><td>{k}</td><td>{String(v ?? '—')}</td></tr>)}</tbody></table></section>
        {cf && <section><h2>Financing</h2><p>Equity {money(cf.equity)} · Debt {money(cf.debt)}{cf.loan ? ` · Instalment ${money(cf.loan.instalment)} · Total interest ${money(cf.loan.totalInterest)}` : ''}</p></section>}
        {cf && <section className="pr-doc-break"><h2>Year-wise cash flow</h2><table className="pr-doc-table pr-doc-small"><thead><tr><th>Year</th><th>Energy</th><th>Revenue</th><th>EBITDA</th><th>Debt service</th><th>Equity cash flow</th><th>DSCR</th></tr></thead>
          <tbody>{cf.rows.map((r: any) => <tr key={r.year}><td>{r.year}</td><td>{kwh(r.energySoldKwh)}</td><td>{money(r.revenue)}</td><td>{money(r.ebitda)}</td><td>{money(r.debtService)}</td><td>{money(r.equityCashflow)}</td><td>{r.dscr?.toFixed(2) ?? '—'}</td></tr>)}</tbody></table></section>}
        {!!scenarios?.length && <section><h2>Scenarios</h2><table className="pr-doc-table"><thead><tr><th>Scenario</th><th>Project IRR</th><th>Equity IRR</th><th>NPV</th><th>Min DSCR</th></tr></thead>
          <tbody>{scenarios.map((s: any) => <tr key={s.name}><td>{s.name}</td><td>{pct(s.summary.projectIrr)}</td><td>{pct(s.summary.equityIrr)}</td><td>{money(s.summary.npv)}</td><td>{s.summary.minDscr?.toFixed(2) ?? '—'}</td></tr>)}</tbody></table></section>}
        <section><h2>Risks and disclaimers</h2><ul className="pr-doc-list pr-doc-small">
          <li>Indicative financial model. Results depend entirely on the assumptions above; confirm generation with site data, costs with quotations and terms with lenders.</li>
          <li>Regulatory charges and eligibility (captive / group captive, open access) vary by state and change over time; confirm with a regulatory adviser.</li>
          <li>Battery projects: cycling, degradation, warranty and replacement assumptions must match the supplier's warranty. Exchange prices are your own inputs, not live data.</li>
          <li>Taxes are {result.cf?.rows?.[0]?.tax ? 'included at the rate entered' : 'excluded unless a tax rate is entered'}. Formula version {formulaVersion}.</li>
        </ul></section>
      </article>
    </div>
  );
}
