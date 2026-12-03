'use client';
import { useParams } from 'next/navigation';
import { Screen } from '@/components/Screen';
import { HtConsumerView, HtGate } from '@/components/HtLeads';

export default function HtConsumerPage() {
  const { id } = useParams<{ id: string }>();
  return (
    <Screen page={{ key: 'unite-solar-ht-consumer', title: 'HT consumer', access: 'authenticated' }}>
      <HtGate>{(lock) => <HtConsumerView id={id} lock={lock} />}</HtGate>
    </Screen>
  );
}
