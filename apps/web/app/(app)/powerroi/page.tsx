'use client';
import Link from 'next/link';
import { CALCULATORS, money, pct } from '@collabiz/powerroi';
import { EmptyState, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';

interface Project { id: string; name: string; type: string; updatedAt: string; mine: boolean; summary: Record<string, number | null>; location: string | null }
const ICON: Record<string, string> = { solar: '☀', wind: '🌬', bess: '🔋', hybrid: '⚡', iex: '⇅', solar_cost: '₹', loan: '🏦', captive: '🏭', boot: '🔑' };

/** POWERROI — Calculate. Compare. Invest. Dashboard: calculators, saved projects and comparison. */
export default function PowerroiHome() {
  const q = useQuery<Project[]>('/powerroi/projects');
  return (
    <Screen page={{ key: 'powerroi', title: 'POWERROI', access: 'partner' }} eyebrow="POWERROI" title="Calculate. Compare. Invest."
      description="Renewable energy investment calculators: solar, wind, BESS, hybrid, IEX trading, bank finance and captive models — 25-year cash flows, IRR, NPV, DSCR and reports. Indicative models; every number comes from your inputs.">
      <div className="pr-tiles">
        {CALCULATORS.map((c) => (
          <Link key={c.type} href={`/powerroi/${c.type}`} className={`pr-tile pr-accent-${c.accent}`} data-calc={c.type}>
            <span className="pr-tile-icon" aria-hidden>{ICON[c.type]}</span><strong>{c.name}</strong><small>{c.summary}</small>
          </Link>
        ))}
        <Link href="/powerroi/compare" className="pr-tile pr-accent-finance"><span className="pr-tile-icon" aria-hidden>⚖</span><strong>Compare projects</strong><small>Side by side, best value per metric</small></Link>
      </div>
      <h2 className="v5-section-title">My projects</h2>
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <Skeleton height={120} /> : !q.data.length ? (
        <EmptyState icon="zap" title="No saved projects yet">Open a calculator, adjust the inputs and save. Saved projects can be compared, exported to Excel and turned into reports, DPRs and investor proposals.</EmptyState>
      ) : (
        <div className="vai-scroll"><table className="vai-table pr-table"><thead><tr><th>Project</th><th>Type</th><th>Investment</th><th>Project IRR</th><th>Equity IRR</th><th>Min DSCR</th><th>Updated</th><th /></tr></thead>
          <tbody>{q.data.map((p) => (
            <tr key={p.id} data-project={p.id}><td><Link href={`/powerroi/projects/${p.id}`}><strong>{p.name}</strong></Link>{!p.mine && <small className="cz-muted"> · shared by your organisation</small>}<br /><small className="cz-muted">{p.location ?? ''}</small></td>
              <td>{CALCULATORS.find((c) => c.type === p.type)?.name}</td><td>{money(p.summary.investment)}</td><td>{pct(p.summary.projectIrr)}</td><td>{pct(p.summary.equityIrr)}</td><td>{p.summary.minDscr?.toFixed(2) ?? '—'}</td>
              <td>{new Date(p.updatedAt).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })}</td><td><Link href={`/powerroi/projects/${p.id}/report`}>Report</Link></td></tr>
          ))}</tbody></table></div>
      )}
    </Screen>
  );
}
