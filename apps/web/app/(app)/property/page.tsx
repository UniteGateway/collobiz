'use client';
import Link from 'next/link';
import { PROPERTY_KIND_LABELS, PROPERTY_MAX_HOLDS, UNIT_STATUS_LABELS, UNIT_TYPE_LABELS, appBrand } from '@collabiz/types';
import { EmptyState, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { AppDash, DashActions, DashHero, DashStats, Meter } from '@/components/AppDashboard';
import { useQuery } from '@/lib/hooks';
import { photo } from '@/lib/photos';
import { crore } from '@/components/Property';

interface Project { id: string; code: string; name: string; kind: string; city: string; owner: string | null; reraNumber: string | null; commissionBps: number; units: number; available: number; availableValue: number; description: string }
interface Hold { id: string; project: string; projectId: string; unitNo: string; unitType: string; price: number; status: string; heldUntil: string | null; buyerName: string | null; commission: number }

const KIND_PHOTO: Record<string, string> = { industrial_park: 'build-site-team', residential: 'property-modern-house', commercial: 'property-tower', plotted: 'property-solar-home', land: 'growth-seedling' };
const STAGES = [['held', 'On hold for your buyer'], ['booked', 'Booked by Unite'], ['sold', 'Sold — commission due']] as const;
const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0);

/** Property sales — Unite projects partners can sell as channel partners: hold units for buyers, earn commission on sales. */
export default function PropertyPage() {
  const q = useQuery<Project[]>('/property/projects');
  const holds = useQuery<Hold[]>('/property/holds');
  const rb = appBrand('real-bricks')!; const pd = appBrand('prodeal')!;
  const h = holds.data ?? [];
  const by = (st: string) => h.filter((x) => x.status === st);
  const p = q.data ?? [];
  return (
    <Screen page={{ key: 'property', title: 'Property sales', access: 'verified-partner' }} header={false}>
      <AppDash accent={rb.accent} app="property">
        <DashHero logos={[{ src: rb.logo!, alt: 'Real Bricks logo' }, { src: pd.logo!, alt: 'ProDeal logo' }]} eyebrow="Real Bricks · ProDeal" title="Property sales"
          image={photo('property-tower')}
          text="Unite Group projects you can sell as a channel partner — industrial plots and sheds, homes and commercial space. Hold a unit for your buyer for 48 hours; Unite completes the booking and you earn commission on the sale." />

        {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : (
          <DashStats label="Your property sales" items={[
            { label: 'Projects open to you', icon: 'building', tone: 'brand', value: q.data ? p.length : '…', hint: q.data ? `${[...new Set(p.map((x) => x.city))].length} cities` : undefined },
            { label: 'Units available', icon: 'grid', value: q.data ? `${sum(p.map((x) => x.available))} of ${sum(p.map((x) => x.units))}` : '…', hint: q.data ? `${crore(sum(p.map((x) => x.availableValue)))} on sale` : undefined },
            { label: 'Your buyers on hold', icon: 'clock', tone: by('held').length ? 'warn' : 'plain', value: holds.data ? `${by('held').length} of ${PROPERTY_MAX_HOLDS}` : '…', hint: 'Each hold lasts 48 hours' },
            { label: 'Commission on sold units', icon: 'earnings', tone: 'good', value: holds.data ? crore(sum(by('sold').map((x) => x.commission))) : '…', hint: holds.data ? `${crore(sum([...by('held'), ...by('booked')].map((x) => x.commission)))} more if held and booked units sell` : undefined },
          ]} />
        )}

        {h.length > 0 && (
          <section className="adash-block" aria-labelledby="buyers-h">
            <h2 id="buyers-h">Your buyers</h2>
            <div className="adash-pipe">{STAGES.map(([st, title]) => (
              <div key={st} className="adash-pipe-col" data-stage={st}>
                <p className="adash-pipe-h">{title} <span>{by(st).length}</span></p>
                <ul>{by(st).map((x) => (
                  <li key={x.id} data-hold={x.unitNo}>
                    <strong>{x.project} · {x.unitNo}</strong>
                    <span className="cz-muted">{UNIT_TYPE_LABELS[x.unitType]} for {x.buyerName}</span>
                    {st === 'held' && x.heldUntil && <span className="cz-muted">Held until {new Date(x.heldUntil).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' })}</span>}
                    <span className="adash-pipe-money">Commission {crore(x.commission)} · {UNIT_STATUS_LABELS[x.status]}</span>
                  </li>
                ))}{!by(st).length && <li className="adash-pipe-empty">None</li>}</ul>
              </div>
            ))}</div>
          </section>
        )}

        <section className="adash-block" aria-labelledby="proj-h">
          <h2 id="proj-h">Projects you can sell</h2>
          {q.error ? null : !q.data ? <Skeleton height={200} /> : !p.length ? <div className="cz-card"><EmptyState icon="building" title="No projects open to partners right now" /></div> : (
            <ul className="adash-projects">{p.map((x) => (
              <li key={x.id}><Link href={`/property/${x.id}`} className="adash-project" data-project={x.name}>
                <img src={photo(KIND_PHOTO[x.kind] ?? 'property-tower')} alt="" />
                <span className="adash-project-tags"><span>{PROPERTY_KIND_LABELS[x.kind]}</span>{x.reraNumber && <span>RERA {x.reraNumber}</span>}</span>
                <span className="adash-project-body">
                  <strong>{x.name}</strong>
                  <span className="cz-muted">{x.owner} · {x.city}</span>
                  <Meter value={x.available} total={x.units} label={`${x.available} of ${x.units} units available`} />
                  <span className="adash-project-row"><span>{x.available} of {x.units} units available</span><span>{crore(x.availableValue)}</span></span>
                  <span className="adash-project-comm">Commission {x.commissionBps / 100}% on sale</span>
                </span>
              </Link></li>
            ))}</ul>
          )}
        </section>

        <DashActions title="More for property partners" items={[
          { title: 'Real Bricks', text: 'Buy, sell, rent, invest and develop — the Real Bricks page.', icon: 'building', href: '/businesses/real-bricks' },
          { title: 'ProDeal', text: 'Discounted property, bidding and investment — the ProDeal page.', icon: 'tenders', href: '/businesses/prodeal' },
          { title: 'Protect your buyer', text: 'Register a lead so the introduction stays yours.', icon: 'leads', href: '/lead-protection' },
          { title: 'Your commissions', text: 'Statements and payouts for sold units.', icon: 'earnings', href: '/commissions' },
        ]} />
      </AppDash>
    </Screen>
  );
}
