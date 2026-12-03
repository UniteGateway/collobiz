'use client';
import { Screen } from '@/components/Screen';
import { HtGate, HtVisits } from '@/components/HtLeads';

export default function HtVisitsPage() {
  return (
    <Screen page={{ key: 'unite-solar-ht-visits', title: 'HT site visits', access: 'authenticated' }}>
      <HtGate>{(lock) => <HtVisits lock={lock} />}</HtGate>
    </Screen>
  );
}
