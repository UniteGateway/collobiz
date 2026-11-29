'use client';
import Link from 'next/link';
import { Alert, ButtonLink, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';

interface Trust {
  score: number; band: string; bandLabel: string; confidence: 'high' | 'medium' | 'limited'; evidence: number; note: string; tips: string[];
  components: { key: string; label: string; points: number; max: number; detail: string; tip: string | null }[];
  history: { day: string; score: number }[];
}
const CONF: Record<string, string> = { high: 'Strong record', medium: 'Growing record', limited: 'Limited record so far' };

/** My Trust Score — the business's own 0–100 score, every part explained, with what raises it. */
export default function TrustPage() {
  const q = useQuery<Trust>('/trust/me');
  const t = q.data;
  return (
    <Screen page={{ key: 'trust', title: 'Trust Score', access: 'partner' }} actions={<ButtonLink href="/proof" variant="secondary">Proof passport</ButtonLink>}
      description="How other businesses see your track record on COLLABIZ — and exactly what raises it.">
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !t ? <Skeleton height={360} /> : (
        <div className="cz-trust" data-trust={t.score}>
          <section className="cz-card cz-trust-hero" aria-label="Your score">
            <div className="cz-trust-ring" data-band={t.band} style={{ ['--p' as string]: `${t.score}` }}><strong>{t.score}</strong><span>of 100</span></div>
            <div>
              <h2>{t.bandLabel}</h2>
              <p className="cz-muted">{CONF[t.confidence]} · {t.evidence} confirmed record{t.evidence === 1 ? '' : 's'}</p>
              {t.history.length > 1 && <p className="cz-muted" style={{ fontSize: 13 }}>History: {t.history.map((h) => `${h.day.slice(5)} ${h.score}`).join(' · ')}</p>}
              <p style={{ fontSize: 13 }} className="cz-muted">{t.note}</p>
            </div>
          </section>
          <section className="cz-card" aria-label="What makes up your score">
            <h2 style={{ marginTop: 0, fontSize: 18 }}>What makes up your score</h2>
            <ul className="cz-trust-parts">
              {t.components.map((c) => (
                <li key={c.key} data-part={c.key}>
                  <div className="cz-trust-part-head"><strong>{c.label}</strong><span>{c.max ? `${c.points} / ${c.max}` : c.points < 0 ? `${c.points}` : '0'}</span></div>
                  {c.max > 0 && <div className="cz-trust-bar" aria-hidden><i style={{ width: `${Math.max(0, (c.points / c.max) * 100)}%` }} /></div>}
                  <p className="cz-muted">{c.detail}</p>
                </li>
              ))}
            </ul>
          </section>
          {t.tips.length > 0 && <Alert tone="info" title="How to raise your score"><ul style={{ margin: 0 }}>{t.tips.map((x) => <li key={x}>{x}</li>)}</ul></Alert>}
          <p className="cz-muted" style={{ fontSize: 13 }}>Other businesses see your score, band and the points per part — not the evidence. See the records behind it in your <Link href="/proof">Proof passport</Link>.</p>
        </div>
      )}
    </Screen>
  );
}
