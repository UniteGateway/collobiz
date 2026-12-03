'use client';
import { Screen } from '@/components/Screen';
import { HtGate, HtLeadsHome } from '@/components/HtLeads';

/** Unite Solar HT consumer leads — confidential; needs a grant and the module password. */
export default function HtLeadsPage() {
  return (
    <Screen page={{ key: 'unite-solar-ht', title: 'HT leads', access: 'authenticated' }} description="Confidential HT consumer list for the Unite Solar team, agents and consultants: open access, project leasing and rooftop EPC prospects, site visits and proposals.">
      <HtGate>{(lock) => <HtLeadsHome lock={lock} />}</HtGate>
    </Screen>
  );
}
