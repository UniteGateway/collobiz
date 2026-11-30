'use client';
import { useParams } from 'next/navigation';
import { CALCULATORS, type CalculatorType } from '@collabiz/powerroi';
import { EmptyState } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { PowerroiCalculator } from '@/components/powerroi/Calculator';

export default function PowerroiCalculatorPage() {
  const { type } = useParams<{ type: string }>();
  const known = CALCULATORS.some((c) => c.type === type);
  return (
    <Screen page={{ key: 'powerroi-calc', title: 'POWERROI calculator', access: 'partner' }} header={false}>
      {known ? <PowerroiCalculator type={type as CalculatorType} /> : <EmptyState icon="warning" title="Unknown calculator">Choose a calculator from POWERROI.</EmptyState>}
    </Screen>
  );
}
