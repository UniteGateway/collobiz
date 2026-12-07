'use client';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { ButtonLink, EmptyState, Skeleton } from '@collabiz/ui';
import { UNITE_DIVISIONS, isUniteApp } from '@collabiz/types';
import { Screen } from '@/components/Screen';
import { AppStatusNote, UniteBizList, divisionSlugs, otherRows, visibleOf, type UniteRow } from '@/components/UniteWorld';
import { useQuery } from '@/lib/hooks';

/** One main Unite business (or "Other"): what it is, and the businesses and apps under it. */
export default function UniteDivisionPage() {
  const { key } = useParams<{ key: string }>();
  const v = useQuery<UniteRow[]>('/ventures');
  const rows = v.data ?? [];
  const d = UNITE_DIVISIONS.find((x) => x.key === key);
  if (!d && key !== 'other') {
    return (
      <Screen page={{ key: 'unite-world', title: 'Unite World', access: 'partner' }} eyebrow="Unite World">
        <EmptyState title="This Unite business was not found" action={<ButtonLink href="/unite-world">Back to Unite World</ButtonLink>} />
      </Screen>
    );
  }
  const self = d?.self ? rows.find((r) => r.slug === d.self) : undefined;
  const { shown, waiting } = d ? visibleOf(d.slugs.concat(divisionSlugs(d, rows).filter((s) => s !== d.self && !d.slugs.includes(s))), rows) : { shown: otherRows(rows), waiting: 0 };
  const selfWaiting = !!d?.self && !!v.data && !self;
  const apps = shown.filter((r) => isUniteApp(r.slug));
  const businesses = shown.filter((r) => !isUniteApp(r.slug));
  const name = d?.name ?? 'Other Unite businesses';
  return (
    <Screen page={{ key: 'unite-world', title: name, access: 'partner' }} eyebrow="Unite World" title={name}
      description={self?.summary ?? d?.tagline ?? 'Unite Group businesses outside the main businesses.'}>
      <p className="cz-gp-crumb"><Link href="/unite-world">Unite World</Link> <span aria-hidden>›</span> {name}</p>
      {d && (
        <section className="cz-uw-dhero" data-testid="uw-division" data-key={d.key}>
          <img src={`/photos/${d.photo}.webp`} alt="" />
          <div>
            <h2>{d.name}</h2>
            <p>{d.tagline}</p>
            <div className="cz-row" style={{ gap: 10, flexWrap: 'wrap' }}>
              {d.href && <ButtonLink href={d.href}>Open {d.name}</ButtonLink>}
              {self && <Link className="cz-btn cz-uw-ghost" href={`/ventures/${self.slug}`}>Partner with {d.name}</Link>}
              {self && <Link className="cz-btn cz-uw-ghost" href={`/businesses/${self.slug}`}>Public page</Link>}
            </div>
          </div>
        </section>
      )}
      {!!d?.tools?.length && (
        <section className="cz-features-group" aria-labelledby="uw-d-tools">
          <h2 id="uw-d-tools" className="v5-section-title">Work with {d.name}</h2>
          <ul className="cz-uw-links" data-testid="uw-division-tools">
            {d.tools.map(([href, label, desc]) => <li key={href}><Link href={href}><strong>{label}</strong><small>{desc}</small></Link></li>)}
          </ul>
        </section>
      )}
      {v.error ? <p className="cz-muted">Unite businesses could not be loaded. <Link href="/ventures">Open the full list</Link>.</p>
        : !v.data ? <Skeleton height={120} />
        : (
          <>
            {businesses.length > 0 && (
              <section className="cz-features-group" aria-labelledby="uw-d-biz">
                <h2 id="uw-d-biz" className="v5-section-title">Businesses</h2>
                <UniteBizList rows={businesses} testId="uw-division-businesses" />
              </section>
            )}
            {apps.length > 0 && (
              <section className="cz-features-group" aria-labelledby="uw-d-apps">
                <h2 id="uw-d-apps" className="v5-section-title">Apps</h2>
                <UniteBizList rows={apps} testId="uw-division-apps" />
                <AppStatusNote />
              </section>
            )}
            {!shown.length && (
              <p className="cz-muted" data-testid="uw-division-soon">{d?.self && self
                ? `More about ${d.name} is coming soon. You can already register your interest on its partner page.`
                : `More about ${name} is coming soon.`}</p>
            )}
            {(waiting > 0 || selfWaiting) && (
              <p className="cz-muted" data-testid="uw-division-waiting">
                {selfWaiting ? `${d!.name} itself` : ''}{selfWaiting && waiting ? ' and ' : ''}{waiting ? `${waiting} ${waiting === 1 ? 'business' : 'businesses'}` : ''} {selfWaiting || waiting > 1 ? 'are' : 'is'} not shown yet: financial and other regulated services open to partners only after regulatory review.
              </p>
            )}
          </>
        )}
    </Screen>
  );
}
