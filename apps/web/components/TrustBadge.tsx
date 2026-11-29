'use client';
import Link from 'next/link';

export interface TrustBadgeData { score: number; band: string; bandLabel: string; confidence?: string }
/** Compact Trust Score badge: score out of 100 and its band. Links to the explanation. */
export function TrustBadge({ t, compact }: { t: TrustBadgeData | null | undefined; compact?: boolean }) {
  if (!t) return null;
  return (
    <Link href="/trust" className="cz-trust-badge" data-band={t.band} title={`Trust Score ${t.score}/100 — ${t.bandLabel}${t.confidence === 'limited' ? ' (limited record so far)' : ''}. Built only from records on COLLABIZ.`}>
      <span className="cz-trust-num">{t.score}</span>{!compact && <span>{t.bandLabel}</span>}
    </Link>
  );
}
