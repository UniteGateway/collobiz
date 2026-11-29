'use client';
import { Suspense, useEffect, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import Link from 'next/link';
import { Alert, Button, ButtonLink, Icon, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';
import { api } from '@/lib/api';
import { ApplyDialog, type FinderProgram } from '@/components/CollabFinder';
import { JoinCards, US_ROLES, UsHero, useRecommendedRole } from '@/components/UniteSolarSite';

/** Join Unite Solar: pick a partner type, see eligibility and terms, then apply (reviewed by Unite Solar — nothing is automatic). */
export default function UniteSolarJoin() { return <Suspense><Join /></Suspense>; }
function Join() {
  const sp = useSearchParams();
  const rec = useRecommendedRole();
  const [role, setRole] = useState<string | null>(sp.get('role'));
  const [applying, setApplying] = useState(false);
  const progs = useQuery<FinderProgram[]>('/collab/programs');
  const intent = useQuery<{ intent: { id: string } | null; org: { city: string | null } }>('/collab/finder/profile');
  useEffect(() => { if (!role && rec) setRole(rec); }, [rec, role]);
  const r = US_ROLES.find((x) => x.role === role);
  const p = r ? progs.data?.find((x) => x.code === r.code) : undefined;
  const [watching, setWatching] = useState(false);
  return (
    <Screen page={{ key: 'unite-solar-join', title: 'Join Unite Solar', access: 'authenticated' }} header={false}>
      <div className="cz-us">
        <UsHero title={<>Join the <span>Unite Solar</span> network</>} sub="Sales agents, channel partners, EPC contractors, franchisees, suppliers, consultants, corporate partners and investors — choose how you want to work with us." />
        <section className="cz-card cz-us-join" aria-label="Choose your partner type">
          <JoinCards selected={role} recommended={rec} onSelect={setRole} />
        </section>
        {progs.error ? <ApiErrorView error={progs.error} onRetry={progs.reload} /> : !r ? <p className="cz-muted">Choose a partner type above to see what it involves.</p> : !p ? <Skeleton height={220} /> : (
          <section className="cz-card cz-us-detail" aria-label={p.title} data-join={r.role}>
            <div><img src={`/photos/${p.photo}.webp`} alt="" aria-hidden /></div>
            <div className="cz-stack" style={{ gap: 8 }}>
              <div className="cz-finder-result-head"><h2 style={{ margin: 0 }}>{p.title}</h2><span className="cz-finder-tag" data-tone={p.status === 'open' ? 'green' : p.status === 'invite_only' ? 'violet' : 'amber'}>{p.statusLabel}</span></div>
              <p style={{ margin: 0 }}>{p.summary}</p>
              <ul className="cz-finder-benefits">{p.benefits.map((b) => <li key={b}>{b}</li>)}</ul>
              <p style={{ margin: 0, fontSize: 14 }}><strong>Eligibility:</strong> {p.eligibility}</p>
              {p.terms && <p style={{ margin: 0, fontSize: 14 }}><strong>Terms:</strong> {p.terms}</p>}
              {p.documents.length > 0 && <p style={{ margin: 0, fontSize: 14 }}><strong>Documents:</strong> {p.documents.join(', ')}</p>}
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
                {p.application ? <ButtonLink href={`/collab/applications/${p.application.id}`}>View application ({p.application.statusLabel})</ButtonLink>
                  : p.applyHref ? <ButtonLink href={p.applyHref}>Compare plans and apply →</ButtonLink>
                  : p.accepting ? <Button onClick={() => setApplying(true)}>{p.action} →</Button>
                  : <Button variant="secondary" onClick={async () => { await api.post(`/collab/programs/${p.code}/notify`, { on: true }); setWatching(true); }}>{watching ? 'We’ll notify you' : 'Notify me when it opens'}</Button>}
                <ButtonLink variant="secondary" href="/collab">Check my fit in Collab</ButtonLink>
              </div>
              <Alert tone="info">Unite Solar reviews every application. Commercial terms, pricing and commissions are set in the agreement issued after approval — nothing is binding until both sides sign in Contracts. <Link href="/collab/programs">How programmes work</Link></Alert>
            </div>
          </section>
        )}
        {applying && p && <ApplyDialog p={p} intentId={intent.data?.intent?.id ?? null} city={intent.data?.org.city ?? null} onClose={() => setApplying(false)} onDone={() => { setApplying(false); progs.reload(); }} />}
        <p className="cz-us-fine"><Icon name="info" size={14} /> Applications use your verified business profile. Eligibility for EPC and supplier partners also uses what you selected in Collab → “What do you have?”.</p>
      </div>
    </Screen>
  );
}
