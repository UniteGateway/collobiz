'use client';
import Link from 'next/link';
import { ButtonLink, EmptyState, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';
import { PublicNotices } from '@/components/PublicNotices';

interface Opp { id: string; code: string; title: string; summary: string; city: string | null; region: string | null; route: string; estimatedValue: number | null; closesAt?: string | null }
interface Q { id: string; code: string; customer: string; city: string; capacityKw: number; status: string }

/** Projects — live solar projects and tenders to work on, and my won solar orders through installation. */
export default function UniteSolarProjects() {
  const o = useQuery<{ items: Opp[]; total: number }>('/opportunities', { paged: 'true', sector: 'solar', limit: '20' });
  const mine = useQuery<Q[]>('/solar/quotes');
  const won = (mine.data ?? []).filter((x) => ['won', 'installed', 'paid'].includes(x.status));
  return (
    <Screen page={{ key: 'unite-solar-projects', title: 'Solar projects', access: 'authenticated' }} actions={<><ButtonLink href="/unite-solar/join?role=epc">Become an EPC partner</ButtonLink><ButtonLink href="/tenders" variant="secondary">All tenders</ButtonLink></>}
      description="Solar EPC work, rooftop projects and tenders open now, and the projects you are delivering.">
      <section className="cz-card" aria-label="My solar projects"><h2 style={{ marginTop: 0, fontSize: 17 }}>My projects</h2>
        {mine.error ? <p className="cz-muted">Your won solar orders appear here once you are a verified Unite Solar partner.</p> : !mine.data ? <Skeleton height={80} /> : !won.length ? <p className="cz-muted">No won projects yet.</p> : (
          <ul className="cz-finder-apps">{won.map((w) => <li key={w.id} style={{ gridTemplateColumns: '1fr auto' }}><div><Link href={`/solar/quotes/${w.id}`}><strong>{w.customer} — {w.capacityKw} kW</strong></Link><span className="cz-muted">{w.code} · {w.city}</span></div><span className="cz-finder-tag" data-tone="green">{w.status}</span></li>)}</ul>)}
      </section>
      <section className="cz-card" aria-label="Open solar projects" style={{ marginTop: 16 }}><h2 style={{ marginTop: 0, fontSize: 17 }}>Open solar projects & tenders</h2>
        {o.error ? <ApiErrorView error={o.error} onRetry={o.reload} /> : !o.data ? <Skeleton height={200} /> : !o.data.items.length ? <EmptyState title="Nothing open right now" icon="sun">New solar projects appear here as they are published.</EmptyState> : (
          <ul className="cz-finder-apps">{o.data.items.map((x) => <li key={x.id} style={{ gridTemplateColumns: '1fr auto' }}><div><Link href={`/opportunities/${x.id}`}><strong>{x.title}</strong></Link><span className="cz-muted">{x.code} · {[x.city, x.region].filter(Boolean).join(', ') || 'India'}</span></div><ButtonLink size="sm" variant="secondary" href={`/opportunities/${x.id}`}>View →</ButtonLink></li>)}</ul>)}
      </section>
      <div style={{ marginTop: 16 }}><PublicNotices title="Solar tenders from SECI and CPPP" query={{ sector: 'solar', kind: 'tender' }} empty="No approved solar tenders right now — SECI and CPPP are checked every morning." /></div>
    </Screen>
  );
}
