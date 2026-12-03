'use client';
import { useState } from 'react';
import { CALCULATORS, kwh, money, pct, type CompareMetric } from '@collabiz/powerroi';
import { Alert, Button, Checkbox, EmptyState, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Project { id: string; name: string; type: string }
interface Result { metrics: CompareMetric[]; projects: { id: string; name: string; type: string; values: Record<string, number | null> }[]; best: Record<string, string[]>; note: string }
const show = (m: CompareMetric, v: number | null | undefined) => (v == null ? '—' : m.unit === 'money' ? money(v) : m.unit === 'pct' ? pct(v) : m.unit === 'kwh' ? kwh(v) : m.unit === 'tariff' ? `₹${v.toFixed(2)}` : v.toFixed(2));

/** Side-by-side comparison of saved projects, normalised by investment, export MW and delivered energy. */
export default function PowerroiCompare() {
  const q = useQuery<Project[]>('/powerroi/projects');
  const [sel, setSel] = useState<string[]>([]);
  const run = useMutation(() => api.post<Result>('/powerroi/compare', { projectIds: sel }));
  const r = run.data;
  return (
    <Screen page={{ key: 'powerroi-compare', title: 'Compare projects', access: 'partner' }} eyebrow="POWERROI" description="Pick two to eight saved projects. The best value for each metric is highlighted; no project is ranked best overall.">
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <Skeleton height={100} /> : q.data.length < 2 ? <EmptyState icon="zap" title="Save at least two projects to compare them" /> : (
        <div className="pr-checks" data-compare-pick>{q.data.map((p) => <Checkbox key={p.id} label={`${p.name} · ${CALCULATORS.find((c) => c.type === p.type)?.name}`} checked={sel.includes(p.id)} onChange={(e) => setSel(e.target.checked ? [...sel, p.id] : sel.filter((x) => x !== p.id))} />)}</div>
      )}
      <Button onClick={() => void run.run()} disabled={sel.length < 2 || sel.length > 8} loading={run.pending}>Compare {sel.length || ''} projects</Button>
      {run.error && <Alert tone="danger">{run.error}</Alert>}
      {r && (
        <>
          <div className="vai-scroll"><table className="vai-table pr-table pr-compare"><thead><tr><th>Metric</th>{r.projects.map((p) => <th key={p.id}>{p.name}</th>)}</tr></thead>
            <tbody>{r.metrics.filter((m) => r.projects.some((p) => p.values[m.key] != null)).map((m) => (
              <tr key={m.key}><td>{m.label}</td>{r.projects.map((p) => <td key={p.id} data-best={r.best[m.key]?.includes(p.id) || undefined}>{show(m, p.values[m.key])}</td>)}</tr>
            ))}</tbody></table></div>
          <p className="cz-muted">{r.note}</p>
        </>
      )}
    </Screen>
  );
}
