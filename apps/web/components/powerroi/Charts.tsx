'use client';
/** Small, dependency-free SVG charts for POWERROI (bars with negatives in red, a tornado, an energy-flow diagram). */

export function Bars({ values, labels, format, label, tone = 'green', height = 160 }: { values: number[]; labels: string[]; format: (n: number) => string; label: string; tone?: 'green' | 'solar' | 'wind' | 'bess' | 'navy'; height?: number }) {
  const w = 640, pad = 28;
  const max = Math.max(0, ...values), min = Math.min(0, ...values);
  const span = max - min || 1;
  const bw = (w - pad * 2) / Math.max(1, values.length);
  const y0 = pad + ((max - 0) / span) * (height - pad * 2);
  return (
    <figure className="pr-chart" aria-label={label}>
      <svg viewBox={`0 0 ${w} ${height}`} role="img" aria-label={label}>
        <line x1={pad} x2={w - pad} y1={y0} y2={y0} className="pr-axis" />
        {values.map((v, i) => {
          const h = (Math.abs(v) / span) * (height - pad * 2);
          return <rect key={i} x={pad + i * bw + bw * 0.15} width={bw * 0.7} y={v >= 0 ? y0 - h : y0} height={Math.max(h, 0.5)} className={`pr-bar ${v < 0 ? 'pr-neg' : `pr-${tone}`}`}><title>{`${labels[i]}: ${format(v)}`}</title></rect>;
        })}
        {labels.map((l, i) => (labels.length <= 30 && (i % Math.ceil(labels.length / 12) === 0) ? <text key={i} x={pad + i * bw + bw / 2} y={height - 6} className="pr-tick" textAnchor="middle">{l}</text> : null))}
        <text x={pad} y={14} className="pr-tick">{format(max)}</text>
        {min < 0 && <text x={pad} y={height - pad + 12} className="pr-tick">{format(min)}</text>}
      </svg>
      <figcaption>{label}</figcaption>
    </figure>
  );
}

export function Tornado({ rows, format, label }: { rows: { label: string; low: number | null; high: number | null; base: number | null }[]; format: (n: number | null) => string; label: string }) {
  const vals = rows.flatMap((r) => [r.low, r.high, r.base]).filter((v): v is number => v != null);
  if (!vals.length) return <p className="cz-muted">Not enough data for a sensitivity chart.</p>;
  const min = Math.min(...vals), max = Math.max(...vals), span = max - min || 1;
  const base = rows[0]?.base ?? 0;
  const x = (v: number) => 180 + ((v - min) / span) * 420;
  return (
    <figure className="pr-chart" aria-label={label}>
      <svg viewBox={`0 0 640 ${rows.length * 30 + 30}`} role="img" aria-label={label}>
        <line x1={x(base)} x2={x(base)} y1={4} y2={rows.length * 30 + 8} className="pr-axis" />
        {rows.map((r, i) => {
          const a = r.low ?? base, b = r.high ?? base;
          return (
            <g key={r.label}>
              <text x={170} y={i * 30 + 22} textAnchor="end" className="pr-tick">{r.label}</text>
              <rect x={Math.min(x(a), x(base))} width={Math.abs(x(a) - x(base))} y={i * 30 + 10} height={16} className={`pr-bar ${a < base ? 'pr-neg' : 'pr-green'}`}><title>−10%: {format(r.low)}</title></rect>
              <rect x={Math.min(x(b), x(base))} width={Math.abs(x(b) - x(base))} y={i * 30 + 10} height={16} className={`pr-bar ${b < base ? 'pr-neg' : 'pr-green'}`}><title>+10%: {format(r.high)}</title></rect>
            </g>
          );
        })}
      </svg>
      <figcaption>{label} — each input moved 10% down and up, one at a time; the centre line is the base case ({format(base)}).</figcaption>
    </figure>
  );
}

/** Solar / wind / grid → direct export or BESS → BESS discharge → consumer or grid, with year-1 energy on each arrow. */
export function EnergyFlow({ y, fmt }: { y: { solarKwh: number; windKwh: number; directExportKwh: number; bessChargeRenewableKwh: number; bessChargeGridKwh: number; bessDischargeKwh: number; deliveredKwh: number; clippedKwh: number; curtailedKwh: number; bessLossKwh: number }; fmt: (n: number) => string }) {
  const box = (x: number, yy: number, t: string, v: string, cls: string) => (
    <g><rect x={x} y={yy} width={150} height={54} rx={12} className={`pr-node ${cls}`} /><text x={x + 75} y={yy + 23} textAnchor="middle" className="pr-node-t">{t}</text><text x={x + 75} y={yy + 42} textAnchor="middle" className="pr-node-v">{v}</text></g>
  );
  const arrow = (x1: number, y1: number, x2: number, y2: number, label: string) => (
    <g><line x1={x1} y1={y1} x2={x2} y2={y2} className="pr-flow" markerEnd="url(#pr-arrow)" /><text x={(x1 + x2) / 2} y={(y1 + y2) / 2 - 6} textAnchor="middle" className="pr-tick">{label}</text></g>
  );
  return (
    <figure className="pr-chart" aria-label="Energy flow, year 1">
      <svg viewBox="0 0 720 260" role="img" aria-label="Energy flow, year 1">
        <defs><marker id="pr-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" className="pr-arrow" /></marker></defs>
        {box(10, 20, 'Solar', fmt(y.solarKwh), 'pr-solar')}
        {y.windKwh > 0 && box(10, 100, 'Wind', fmt(y.windKwh), 'pr-wind')}
        {y.bessChargeGridKwh > 0 && box(10, 180, 'Grid / IEX', fmt(y.bessChargeGridKwh), 'pr-navy')}
        {box(285, 140, 'BESS', `out ${fmt(y.bessDischargeKwh)}`, 'pr-bess')}
        {box(560, 60, 'Consumer / grid', fmt(y.deliveredKwh), 'pr-green')}
        {arrow(160, 47, 558, 80, `direct ${fmt(y.directExportKwh)}`)}
        {arrow(160, 60, 290, 150, `charge ${fmt(y.bessChargeRenewableKwh)}`)}
        {y.bessChargeGridKwh > 0 && arrow(160, 205, 284, 180, `grid ${fmt(y.bessChargeGridKwh)}`)}
        {arrow(436, 160, 558, 100, `discharge ${fmt(y.bessDischargeKwh)}`)}
      </svg>
      <figcaption>Year 1. Battery losses {fmt(y.bessLossKwh)}; clipped {fmt(y.clippedKwh)}; curtailed {fmt(y.curtailedKwh)}. The battery only shifts energy it was charged with.</figcaption>
    </figure>
  );
}
