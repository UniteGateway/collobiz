'use client';
import Link from 'next/link';
import { Skeleton } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { AppStatusNote, UNITE_APPS, UniteBizList, visibleOf, type UniteRow } from '@/components/UniteWorld';
import { useQuery } from '@/lib/hooks';

/** Unite Apps: the innovation apps of Unite Group, kept apart from the main businesses. Each shows its main business. */
export default function UniteApps() {
  const v = useQuery<UniteRow[]>('/ventures');
  const { shown, waiting } = visibleOf(UNITE_APPS, v.data ?? []);
  const live = shown.filter((r) => r.featuresEnabled).length;
  return (
    <Screen page={{ key: 'unite-world', title: 'Unite Apps', access: 'partner' }} eyebrow="Unite World" title="Unite Apps"
      description="Innovation apps from Unite Group. Apps that are still being built show as a microsite: what the app will do and how to get in touch.">
      <p className="cz-gp-crumb"><Link href="/unite-world">Unite World</Link> <span aria-hidden>›</span> Unite Apps</p>
      {v.error ? <p className="cz-muted">Unite apps could not be loaded. <Link href="/ventures">Open the full list</Link>.</p>
        : !v.data ? <Skeleton height={160} />
        : (
          <>
            <p data-testid="uw-apps-count"><strong>{shown.length} apps</strong> · {live} live · {shown.length - live} microsite only{waiting ? ` · ${waiting} waiting for regulatory review (not shown)` : ''}</p>
            <AppStatusNote />
            <UniteBizList rows={shown} showDivision testId="uw-apps" />
          </>
        )}
    </Screen>
  );
}
