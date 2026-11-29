'use client';
import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { Button, Icon } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { DashboardCard, JoinCards, Opportunities, QuickActions, QuoteCard, UsHero, useRecommendedRole } from '@/components/UniteSolarSite';

/** Unite Solar overview — how anyone can work with Unite Solar: join as a partner, build a quote, see opportunities and their own dashboard. */
export default function UniteSolarOverview() {
  const router = useRouter();
  const rec = useRecommendedRole();
  const [role, setRole] = useState<string | null>(null);
  const chosen = role ?? rec;
  return (
    <Screen page={{ key: 'unite-solar', title: 'Unite Solar', access: 'authenticated' }} header={false}>
      <div className="cz-us" data-unite-solar>
        <UsHero />
        <div className="cz-us-row">
          <section className="cz-card cz-us-join" aria-label="Join Unite Solar network">
            <header className="cz-us-head"><Icon name="teams" size={28} /><div><h2>Join Unite Solar network</h2><p>Select your preferred business relationship.</p></div></header>
            <JoinCards selected={chosen} recommended={rec} onSelect={setRole} />
            <div className="cz-us-center"><Button onClick={() => router.push(`/unite-solar/join${chosen ? `?role=${chosen}` : ''}`)}><Icon name="sparkles" size={16} />Become a partner →</Button></div>
          </section>
          <QuoteCard />
        </div>
        <div className="cz-us-row">
          <Opportunities />
          <div className="cz-us-side"><DashboardCard /><QuickActions /></div>
        </div>
      </div>
    </Screen>
  );
}
