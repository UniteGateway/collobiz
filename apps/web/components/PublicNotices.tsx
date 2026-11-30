'use client';
/** Public notices (tenders, schemes) read daily from official sources and approved by Unite. Always shows the source and links out. */
import { Icon, Skeleton } from '@collabiz/ui';
import { useQuery } from '@/lib/hooks';

export interface Notice { id: string; kind: string; title: string; summary: string | null; organisation: string | null; refNo: string | null; url: string; publishedOn: string | null; closesOn: string | null; state: string | null; source: string; foundOn: string; note: string }
const fmtDate = (d: string | null) => (d ? new Date(`${d}T00:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : null);
const daysLeft = (d: string | null) => (d ? Math.ceil((new Date(`${d}T23:59:59`).getTime() - Date.now()) / 86400000) : null);

export function NoticeList({ items }: { items: Notice[] }) {
  return (
    <ul className="cz-notices">
      {items.map((n) => {
        const left = daysLeft(n.closesOn);
        return (
          <li key={n.id} data-notice={n.id}>
            <div className="cz-notice-head"><span className="cz-finder-tag" data-tone="sky">{n.kind === 'tender' ? 'Public tender' : n.kind === 'scheme' ? 'Government scheme' : 'Scheme update'}</span>{left != null && <span className="cz-finder-tag" data-tone={left <= 7 ? 'amber' : 'grey'}>{left <= 0 ? 'Closes today' : `Closes in ${left} day${left === 1 ? '' : 's'}`}</span>}</div>
            <a href={n.url} target="_blank" rel="noopener noreferrer" className="cz-notice-title">{n.title} <Icon name="external" size={13} /></a>
            <small className="cz-muted">{[n.organisation, n.refNo, n.closesOn ? `Closing ${fmtDate(n.closesOn)}` : null].filter(Boolean).join(' · ')}</small>
            {n.summary && n.kind !== 'tender' && <small>{n.summary}</small>}
            <small className="cz-muted">Source: {n.source} · found {fmtDate(n.foundOn)} · apply on the official site</small>
          </li>
        );
      })}
    </ul>
  );
}

export function PublicNotices({ title = 'Public tenders from official portals', query = {}, empty = 'No approved public tenders right now — new ones are checked every morning.' }: { title?: string; query?: Record<string, string>; empty?: string }) {
  const q = useQuery<Notice[]>('/public-notices', { limit: '12', ...query });
  return (
    <section className="cz-card" aria-label={title} data-public-notices>
      <header className="cz-us-head"><Icon name="globe" size={22} /><div><h2 style={{ fontSize: 18 }}>{title}</h2><p>Read every morning from CPPP, SECI and PM Surya Ghar and checked by Unite. Not COLLABIZ offers — apply on the official site.</p></div></header>
      {!q.data ? <Skeleton height={120} /> : q.data.length ? <NoticeList items={q.data} /> : <p className="cz-muted">{empty}</p>}
    </section>
  );
}
