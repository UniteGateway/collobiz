'use client';
import { useParams } from 'next/navigation';
import { Screen } from '@/components/Screen';
import { HtGate, HtProposalView } from '@/components/HtLeads';

export default function HtProposalPage() {
  const { id } = useParams<{ id: string }>();
  return (
    <Screen page={{ key: 'unite-solar-ht-proposal', title: 'HT proposal', access: 'authenticated' }} header={false}>
      <HtGate>{(lock) => <HtProposalView id={id} lock={lock} />}</HtGate>
    </Screen>
  );
}
