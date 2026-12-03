'use client';
import { useParams } from 'next/navigation';
import type { CalculatorType } from '@collabiz/powerroi';
import { LoadingState } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { PowerroiCalculator } from '@/components/powerroi/Calculator';
import { useQuery } from '@/lib/hooks';

export default function PowerroiProjectPage() {
  const { id } = useParams<{ id: string }>();
  const q = useQuery<{ project: { type: CalculatorType } }>(`/powerroi/projects/${id}`);
  return (
    <Screen page={{ key: 'powerroi-project', title: 'POWERROI project', access: 'partner' }} header={false}>
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : <PowerroiCalculator type={q.data.project.type} projectId={id} />}
    </Screen>
  );
}
