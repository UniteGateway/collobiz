'use client';
import Link from 'next/link';
import { Alert, ButtonLink, EmptyState, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { useQuery } from '@/lib/hooks';
import { inr } from '@/components/UniteSolar';

interface Q { id: string; code: string; customer: string; city: string; model: string; capacityKw: number; total: number; status: string; createdAt: string; validUntil: string | null }
const LABEL: Record<string, string> = { draft: 'Draft', sent: 'Sent', accepted: 'Accepted', won: 'Won', installed: 'Installed', paid: 'Paid', declined: 'Declined', expired: 'Expired' };
const GROUPS: [string, string[]][] = [['In discussion', ['draft', 'sent']], ['Accepted & won', ['accepted', 'won', 'installed', 'paid']], ['Closed', ['declined', 'expired']]];

/** My proposals — every Unite Solar quotation, grouped by where it stands. Opening one shows the full proposal and its PDF. */
export default function UniteSolarProposals() {
  const q = useQuery<Q[]>('/solar/quotes');
  const denied = !!q.error && (q.error as { status?: number }).status === 403;
  return (
    <Screen page={{ key: 'unite-solar-proposals', title: 'Proposals', access: 'authenticated' }} actions={<ButtonLink href="/solar/new">Build a quote</ButtonLink>}
      description="Quotations you prepared for customers — draft, sent, revised, accepted, won or expired.">
      {denied ? <Alert tone="info" title="For verified Unite Solar partners">Quotes and proposals open once your business is verified and approved as a Unite Solar partner. <Link href="/unite-solar/join">Join as a partner</Link></Alert>
        : q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <Skeleton height={300} /> : !q.data.length ? <EmptyState title="No proposals yet" icon="documents" action={<ButtonLink href="/solar/new">Build your first quote</ButtonLink>}>Upload a customer’s bill or type two numbers from it to price a system.</EmptyState> : (
        <div className="cz-stack">{GROUPS.map(([g, st]) => { const rows = q.data!.filter((x) => st.includes(x.status)); return rows.length ? (
          <section key={g} className="cz-card" aria-label={g}><h2 style={{ marginTop: 0, fontSize: 17 }}>{g} ({rows.length})</h2>
            <div className="vai-scroll"><table className="vai-table"><thead><tr><th>Proposal</th><th>Customer</th><th>Model</th><th>Size</th><th>Value</th><th>Status</th></tr></thead>
              <tbody>{rows.map((r) => <tr key={r.id}><td><Link href={`/solar/quotes/${r.id}`}>{r.code}</Link></td><td>{r.customer}, {r.city}</td><td>{r.model.toUpperCase()}</td><td>{r.capacityKw} kW</td><td>{inr(r.total)}</td><td>{LABEL[r.status] ?? r.status}</td></tr>)}</tbody></table></div>
          </section>) : null; })}</div>
      )}
    </Screen>
  );
}
