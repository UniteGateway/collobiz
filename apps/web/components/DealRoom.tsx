'use client';
/**
 * Pieces of the Business deals page and the deal dashboard: the owner's return chart (one series, crosshair tooltip,
 * screen-reader table), the risk meter (gauge + every factor that moved it), video embeds that load only on click.
 */
import { useEffect, useRef, useState } from 'react';
import { Icon } from '@collabiz/ui';

export interface RiskView { score: number; band: 'lower' | 'medium' | 'higher'; bandLabel: string; factors: { label: string; effect: number }[]; note: string }
export interface RoiView {
  investment: number; monthlyRevenue: number; monthlyCost: number; startMonth: number; horizonMonths: number; basis: string;
  monthlyNet: number; paybackMonth: number | null; totalNet: number; roiPercent: number; points: { month: number; cumulative: number }[];
  checked: { by: string; at: string } | null;
}
export interface DealDoc { id: string; kind: string; kindLabel: string; title: string; size: number; mime: string; access: string; accessLabel: string; canOpen: boolean; need: string | null; addedAt: string }
export interface Dashboard {
  id: string; code: string; title: string; summary: string; category: string; categoryLabel: string; side: string; sector: string; sectorName: string; city: string | null; region: string | null;
  eligibility: string | null; territory: string | null; upfrontRequired: boolean; upfrontAmount: number | null; expiresOn: string; publishedAt: string | null; status: string; live: boolean; regulated: boolean;
  owner: { name: string; city: string | null; verified: boolean; unite: boolean }; source: string; sourceLabel: string; sourceUrl: string | null;
  roi: RoiView | null; risk: RiskView; securities: { kind: string; label: string; detail: string; value?: string }[];
  market: { size?: string; demand?: string; competition?: string; location?: string; sources: { label: string; url?: string }[] } | null;
  videos: { title: string; url: string }[]; media: { id: string; title: string; url: string }[]; documents: DealDoc[];
  expert: { available: boolean; mine: { reference: string; status: string; statusLabel: string; startsAt: string | null; room: string | null } | null };
  viewer: { signedIn: boolean; hasOrg: boolean; isOwner: boolean; canEdit: boolean; canConnect: boolean; myInterest: { reference: string; status: string } | null };
  notice: string | null; updatedAt: string | null;
}

/** Rupees, short: ₹4.5 L, ₹1.2 Cr. */
export const rupees = (r: number) => {
  const a = Math.abs(r); const s = r < 0 ? '−' : '';
  if (a >= 1e7) return `${s}₹${(a / 1e7).toFixed(a >= 1e9 ? 0 : 2).replace(/\.?0+$/, '')} Cr`;
  if (a >= 1e5) return `${s}₹${(a / 1e5).toFixed(2).replace(/\.?0+$/, '')} L`;
  return `${s}₹${Math.round(a).toLocaleString('en-IN')}`;
};
export const fileSize = (b: number) => (b >= 1048576 ? `${(b / 1048576).toFixed(1)} MB` : `${Math.max(1, Math.round(b / 1024))} KB`);
export const RISK_ICON = { lower: 'success', medium: 'warning', higher: 'alert' } as const;
export const RISK_DOT = { lower: '#1F7A3A', medium: '#B54708', higher: '#B42318' } as const;

const LINE = '#2a78d6';

function useWidth<T extends HTMLElement>() {
  const ref = useRef<T>(null); const [w, setW] = useState(640);
  useEffect(() => {
    const el = ref.current; if (!el) return;
    const ro = new ResizeObserver(([e]) => setW(Math.max(260, Math.round(e.contentRect.width))));
    ro.observe(el); return () => ro.disconnect();
  }, []);
  return [ref, w] as const;
}
const niceStep = (span: number) => { const raw = span / 4; const p = 10 ** Math.floor(Math.log10(raw || 1)); return [1, 2, 2.5, 5, 10].map((m) => m * p).find((s) => s >= raw) ?? raw; };

/** Money in and out over time from the owner's figures: one line, the zero line, and where it pays back. */
export function RoiChart({ points, paybackMonth }: { points: { month: number; cumulative: number }[]; paybackMonth: number | null }) {
  const [ref, W] = useWidth<HTMLDivElement>();
  const [hover, setHover] = useState<number | null>(null);
  const H = 260, P = { l: 64, r: 16, t: 16, b: 30 };
  const lo = Math.min(0, ...points.map((p) => p.cumulative)), hi = Math.max(0, ...points.map((p) => p.cumulative));
  const step = niceStep(hi - lo); const y0 = Math.floor(lo / step) * step, y1 = Math.ceil(hi / step) * step || step;
  const last = points[points.length - 1].month;
  const x = (m: number) => P.l + (m / last) * (W - P.l - P.r);
  const y = (v: number) => P.t + (1 - (v - y0) / (y1 - y0)) * (H - P.t - P.b);
  const line = points.map((p, i) => `${i ? 'L' : 'M'}${x(p.month).toFixed(1)},${y(p.cumulative).toFixed(1)}`).join('');
  const area = `${line}L${x(last).toFixed(1)},${y(0).toFixed(1)}L${x(0).toFixed(1)},${y(0).toFixed(1)}Z`;
  const ticks: number[] = []; for (let v = y0; v <= y1 + 1e-6; v += step) ticks.push(v);
  const xStep = last <= 24 ? 6 : 12; const xTicks: number[] = []; for (let m = 0; m <= last; m += xStep) xTicks.push(m);
  const pick = (clientX: number) => {
    const r = ref.current!.getBoundingClientRect();
    const m = Math.round(((clientX - r.left - P.l) / (W - P.l - P.r)) * last);
    setHover(Math.max(0, Math.min(last, m)));
  };
  const h = hover !== null ? points[hover] : null;
  const end = points[points.length - 1];
  return (
    <div ref={ref} className="cz-dr-chart" data-roi-chart>
      <svg width={W} height={H} role="img" aria-label={`Money in and out over ${last} months, from the owner’s figures${paybackMonth ? `; pays back in month ${paybackMonth}` : ''}`}
        onMouseMove={(e) => pick(e.clientX)} onMouseLeave={() => setHover(null)} onTouchStart={(e) => pick(e.touches[0].clientX)} onTouchMove={(e) => pick(e.touches[0].clientX)}>
        <g className="grid">{ticks.map((v) => <line key={v} x1={P.l} x2={W - P.r} y1={y(v)} y2={y(v)} />)}</g>
        <g className="axis">
          {ticks.map((v) => <text key={v} x={P.l - 8} y={y(v) + 4} textAnchor="end">{rupees(v)}</text>)}
          {xTicks.map((m) => <text key={m} x={x(m)} y={H - 8} textAnchor="middle">{m === 0 ? 'Start' : `M${m}`}</text>)}
        </g>
        <path d={area} fill={LINE} opacity={0.1} />
        <line className="zero" x1={P.l} x2={W - P.r} y1={y(0)} y2={y(0)} />
        <path d={line} fill="none" stroke={LINE} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />
        {paybackMonth !== null && (
          <g>
            <line x1={x(paybackMonth)} x2={x(paybackMonth)} y1={P.t} y2={H - P.b} stroke="#1F7A3A" strokeDasharray="4 4" />
            <circle cx={x(paybackMonth)} cy={y(points[paybackMonth].cumulative)} r={5} fill="#1F7A3A" stroke="#fff" strokeWidth={2} />
            <text x={Math.min(x(paybackMonth) + 8, W - P.r - 120)} y={P.t + 12} fontSize={12} fontWeight={700} fill="#0B1B33">Pays back · month {paybackMonth}</text>
          </g>
        )}
        <circle cx={x(end.month)} cy={y(end.cumulative)} r={4} fill={LINE} stroke="#fff" strokeWidth={2} />
        {h && (<g>
          <line x1={x(h.month)} x2={x(h.month)} y1={P.t} y2={H - P.b} stroke="#0B1B33" strokeOpacity={0.35} />
          <circle cx={x(h.month)} cy={y(h.cumulative)} r={5} fill={LINE} stroke="#fff" strokeWidth={2} />
        </g>)}
      </svg>
      {h && <div className="cz-dr-tip" style={{ left: Math.min(Math.max(x(h.month), 70), W - 70), top: y(h.cumulative) - 10 }}>{h.month === 0 ? 'Start' : `Month ${h.month}`}<b>{rupees(h.cumulative)}</b>{h.cumulative < 0 ? 'still to recover' : 'ahead after paying back'}</div>}
      <table className="cz-sr-only"><caption>Money in and out by month (owner’s figures)</caption><tbody>
        {points.filter((p) => p.month % xStep === 0 || p.month === paybackMonth).map((p) => <tr key={p.month}><th scope="row">{p.month === 0 ? 'Start' : `Month ${p.month}`}</th><td>{rupees(p.cumulative)}</td></tr>)}
      </tbody></table>
    </div>
  );
}

/** Half-circle gauge: three bands, the needle at the score, and the band named in words with an icon. */
export function RiskGauge({ risk }: { risk: RiskView }) {
  const R = 90, cx = 110, cy = 104;
  const pt = (s: number, r = R) => { const a = Math.PI * (1 - s / 100); return [cx + r * Math.cos(a), cy - r * Math.sin(a)]; };
  const arc = (a: number, b: number) => { const [x1, y1] = pt(a); const [x2, y2] = pt(b); return `M${x1},${y1} A${R},${R} 0 0 1 ${x2},${y2}`; };
  const bands: [number, number, string, RiskView['band']][] = [[0, 33, '#7CC58F', 'lower'], [34, 66, '#F2B66B', 'medium'], [67, 100, '#EB8B80', 'higher']];
  const [nx, ny] = pt(risk.score, R - 22);
  return (
    <div className="cz-dr-gauge" data-risk-meter={risk.band}>
      <svg width={220} height={124} viewBox="0 0 220 124" aria-hidden>
        {bands.map(([a, b, c, k]) => <path key={k} d={arc(a + 0.8, b - 0.8)} stroke={c} strokeWidth={risk.band === k ? 18 : 12} strokeOpacity={risk.band === k ? 1 : 0.45} fill="none" strokeLinecap="round" />)}
        <line x1={cx} y1={cy} x2={nx} y2={ny} stroke="#0B1B33" strokeWidth={3} strokeLinecap="round" />
        <circle cx={cx} cy={cy} r={7} fill="#0B1B33" />
        <text x={16} y={120} fontSize={11} fill="#6B778C">Lower</text><text x={204} y={120} fontSize={11} fill="#6B778C" textAnchor="end">Higher</text>
      </svg>
      <strong>{risk.score}<small style={{ fontSize: 14, color: '#6B778C', fontWeight: 500 }}> / 100</small></strong>
      <span className={`cz-dr-band-${risk.band}`}><Icon name={RISK_ICON[risk.band]} size={15} />{risk.bandLabel}</span>
    </div>
  );
}

const embedOf = (url: string) => {
  const yt = url.match(/(?:youtube\.com\/(?:watch\?v=|embed\/|shorts\/)|youtu\.be\/)([\w-]{6,})/i);
  if (yt) return `https://www.youtube-nocookie.com/embed/${yt[1]}?autoplay=1`;
  const vm = url.match(/vimeo\.com\/(?:video\/)?(\d+)/i);
  return vm ? `https://player.vimeo.com/video/${vm[1]}?autoplay=1` : null;
};

/** Loads the player only when the viewer presses play (nothing is fetched from the video site before that). */
export function VideoEmbed({ title, url }: { title: string; url: string }) {
  const [on, setOn] = useState(false);
  const src = embedOf(url);
  return (
    <div className="cz-dr-video" data-video>
      {on && src ? <iframe src={src} title={title} allow="autoplay; encrypted-media; picture-in-picture" allowFullScreen loading="lazy" />
        : src ? <button type="button" onClick={() => setOn(true)}><span aria-hidden>▶</span>{title}</button>
        : <a className="cz-dr-cta ghost" style={{ position: 'absolute', inset: 'auto 12px 12px' }} href={url} target="_blank" rel="noopener noreferrer">{title}</a>}
    </div>
  );
}
