'use client';
import Link from 'next/link';
import { ButtonLink, Skeleton } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';
import { DashboardCard, QuickActions, useUsDashboard } from '@/components/UniteSolarSite';


/** My Unite Solar — applications, quotations, franchise, commissions and this week’s actions in one place. */
export default function UniteSolarWorkspace() {
  const { mine, apps } = useUsDashboard();
  const net = useQuery<{ units: { id: string; status: string }[] }>('/network/mine');
  const units = net.data?.units ?? [];
  return (
    <Screen page={{ key: 'unite-solar-workspace', title: 'My Unite Solar', access: 'authenticated' }} actions={<ButtonLink href="/action-os" variant="secondary">This week’s action plan</ButtonLink>}
      description="Your applications, quotations, projects, franchise and commissions with Unite Solar.">
      <div className="cz-us-row">
        <DashboardCard />
        <QuickActions />
      </div>
      <div className="cz-us-row" style={{ marginTop: 16 }}>
        <section className="cz-card" aria-label="My applications"><h2 style={{ marginTop: 0, fontSize: 17 }}>My partner applications</h2>
          {!apps.data ? <Skeleton height={80} /> : !mine.length ? <p className="cz-muted">None yet. <Link href="/unite-solar/join">Join as a partner</Link></p> : (
            <ul className="cz-finder-apps">{mine.map((a) => <li key={a.id} style={{ gridTemplateColumns: '1fr auto' }}><div><Link href={`/collab/applications/${a.id}`}><strong>{a.program.title}</strong></Link><span className="cz-muted">{a.code}</span></div><span className="cz-finder-tag" data-tone="blue">{a.statusLabel}</span></li>)}</ul>)}
        </section>
        <section className="cz-card" aria-label="Franchise"><h2 style={{ marginTop: 0, fontSize: 17 }}>Franchise</h2>
          {units.length ? <p>You have a franchise application or unit. <Link href="/unite-solar/my">Open my franchise</Link> · <Link href="/unite-solar/sales">Sales & orders</Link> · <Link href="/unite-solar/earnings">Earnings</Link></p>
            : <p className="cz-muted">No franchise yet. <Link href="/unite-solar/franchise">Compare franchise plans</Link></p>}
        </section>
      </div>
    </Screen>
  );
}
