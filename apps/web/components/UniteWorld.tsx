'use client';
import Link from 'next/link';
import { Icon, StatusBadge } from '@collabiz/ui';
import { UNITE_APPS, UNITE_DIVISIONS, divisionOf, isUniteApp, type UniteDivision } from '@collabiz/types';
import { VentureMark, stageLabel, type Venture } from '@/components/Ventures';

/** A Unite business as the partner list (/ventures) returns it. Businesses waiting for regulatory review are not in that list. */
export type UniteRow = Venture & { myInterest: string | null; openOffers: number; featuresEnabled?: boolean; brandProduct?: boolean };

/** A Unite brand product added later by an admin, not yet in the fixed lists: it belongs to Unite Manufacturing. */
const newBrandProduct = (r: UniteRow) => !!r.brandProduct && !divisionOf(r.slug) && !isUniteApp(r.slug);

/** The main business a row belongs to, if any. */
export const divisionOfRow = (r: UniteRow) => divisionOf(r.slug) ?? (newBrandProduct(r) ? UNITE_DIVISIONS.find((d) => d.key === 'manufacturing') ?? null : null);

/** Every business that belongs to a main business: its own record first, then the rest (and, for Unite Manufacturing, brand products added later). */
export const divisionSlugs = (d: UniteDivision, rows: UniteRow[] = []) => [
  ...(d.self ? [d.self, ...d.slugs] : d.slugs),
  ...(d.key === 'manufacturing' ? rows.filter(newBrandProduct).map((r) => r.slug) : []),
];

/** Splits a list of slugs into the businesses a partner can see now and how many are waiting for regulatory review. */
export function visibleOf(slugs: string[], rows: UniteRow[]) {
  const bySlug = new Map(rows.map((r) => [r.slug, r]));
  const shown = slugs.map((s) => bySlug.get(s)).filter((r): r is UniteRow => !!r);
  return { shown, waiting: slugs.length - shown.length };
}

/** Businesses that are neither an app nor under a main business (the "Other" tile). */
export const otherRows = (rows: UniteRow[]) => rows.filter((r) => !divisionOfRow(r) && !isUniteApp(r.slug));

/** A main-business count line, e.g. "4 businesses · 1 open to partners". */
export function countLine(shown: UniteRow[], waiting: number) {
  if (!shown.length) return waiting ? 'Waiting for regulatory review' : 'Coming soon';
  const open = shown.filter((r) => r.open).length;
  return `${shown.length} business${shown.length === 1 ? '' : 'es'}${open ? ` · ${open} open to partners` : ''}${waiting ? ` · ${waiting} in review` : ''}`;
}

export { UNITE_APPS, UNITE_DIVISIONS };

/** One business or app in Unite World, with its stage and, for apps, whether the app itself is live or only a microsite. */
export function UniteBizList({ rows, showDivision = false, testId }: { rows: UniteRow[]; showDivision?: boolean; testId?: string }) {
  return (
    <ul className="cz-uw-biz cz-uw-biz-full" data-testid={testId}>
      {rows.map((b) => {
        const app = isUniteApp(b.slug);
        const div = showDivision ? divisionOfRow(b) : null;
        return (
          <li key={b.id} data-slug={b.slug}>
            <Link href={`/ventures/${b.slug}`}>
              <VentureMark name={b.name} sector={b.sector} slug={b.slug} />
              <span>
                <strong>{b.name}</strong>
                <small>{b.tagline}</small>
                <span className="cz-uw-tags">
                  <StatusBadge status={b.stage} tone={b.stage === 'live' ? 'success' : b.stage === 'pilot' ? 'info' : 'neutral'} label={stageLabel(b.stage)} />
                  {app && (b.featuresEnabled
                    ? <StatusBadge status="app_live" tone="success" label="App live" />
                    : <StatusBadge status="microsite" tone="neutral" label="Microsite only" />)}
                  {b.open && <StatusBadge status="open" tone="success" label="Open to partners" />}
                  {div && <span className="cz-uw-div">{div.name}</span>}
                </span>
              </span>
            </Link>
          </li>
        );
      })}
    </ul>
  );
}

/** Explains the two labels apps carry. */
export function AppStatusNote() {
  return (
    <p className="cz-muted cz-uw-note" data-testid="uw-app-note">
      <Icon name="info" size={14} /> <span><strong>App live</strong>: the app&apos;s own features work in COLLABIZ. <strong>Microsite only</strong>: the app is still being built. Its page explains what it will do and takes enquiries; the features switch on when Unite says it is ready.</span>
    </p>
  );
}
