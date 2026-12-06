'use client';
import { useState } from 'react';
import { BannerHeader } from '@/components/Banner';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { VENTURE_ROLE_LABELS, VENTURE_STAGES, VENTURE_STAGE_LABELS, levelLabel, regionLabel, sectorName } from '@collabiz/types';
import { Alert, Button, Card, DescriptionList, EmptyState, Icon, Kpi, LoadingState, Select, StatusBadge, TextArea, TextInput } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';
import { useSession } from '@/lib/session';

interface Interest { id: string; partner: string; city: string | null; level: string; roles: string[]; regions: string[]; message: string; status: string; decisionNote: string | null; updatedAt: string }
interface Detail { id: string; slug: string; name: string; category: string; sector: string; tagline: string; summary: string; stage: string; open: boolean; availability: string; company: string | null; groupCompanyOrgId: string | null; regulated: boolean; regulatedReason: string | null; cleared: boolean; featuresEnabled: boolean; clearanceNote: string | null; roles: string[]; interests: Interest[]; offers: { id: string; code: string; title: string; status: string }[]; sales: { leads: number; won: number; wonValue: number }; enquiries: Enquiry[] }
interface Enquiry { id: string; reference: string; kind: string | null; name: string; email: string; phone: string | null; city: string | null; organization: string | null; message: string; status: string; createdAt: string; introducedBy: string | null; crmDealId: string | null; details: { projectName?: string; visitDate?: string | null; item?: { type: string; title: string }; request?: { intentLabel: string; quantity: number | null; unit: string | null; feedstock: string | null; state: string | null } } | null }
const INTEREST: Record<string, string> = { pending: 'Awaiting decision', approved: 'Promoter', declined: 'Declined', withdrawn: 'Withdrawn' };

/** One Unite business: settings, promotion requests and results. */
export default function VentureAdmin() {
  const { id } = useParams<{ id: string }>();
  const { me } = useSession();
  const q = useQuery<Detail>(`/admin/ventures/${id}`);
  const [note, setNote] = useState('');
  const save = useMutation(async (b: Record<string, unknown>) => { await api.request('PATCH', `/admin/ventures/${id}`, b); q.reload(); return true; });
  const clear = useMutation(async () => { await api.post(`/admin/ventures/${id}/clearance`, { note }); setNote(''); q.reload(); return true; });
  if (q.loading) return <LoadingState />;
  if (q.error) return <ApiErrorView error={q.error} onRetry={q.reload} />;
  const v = q.data!;
  const locked = v.regulated && !v.cleared;
  return (
    <div>
      <BannerHeader title={v.name} breadcrumb="Unite Group Administration / Unite businesses" description={`${v.tagline} · ${v.category}`}
        actions={<div className="cz-row">{!locked && <Button size="sm" variant={v.open ? 'secondary' : 'accent'} loading={save.pending} onClick={() => save.run({ open: !v.open })}>{v.open ? 'Close to partners' : 'Open to partners'}</Button>}<StatusBadge status={locked ? 'on_hold' : v.open ? 'open' : 'pending'} label={v.availability} /></div>} />
      <p style={{ marginTop: -6 }}><Link href="/ventures" className="cz-back"><Icon name="prev" size={14} />All businesses</Link></p>
      {save.error && <Alert tone="danger">{save.error}</Alert>}
      {locked && (
        <Card title="Regulatory review required">
          <Alert tone="warning">{v.regulatedReason}. Partners and the public cannot see or promote {v.name} until a super admin records that the review is complete.</Alert>
          {me?.platformRoles.includes('super_admin') && (
            <>{clear.error && <Alert tone="danger">{clear.error}</Alert>}
              <TextInput label="Clearance record (licence, legal opinion or regulated partner reference)" value={note} onChange={(e) => setNote(e.target.value)} />
              <Button variant="danger" disabled={note.trim().length < 20} loading={clear.pending} onClick={() => clear.run()}>Record regulatory clearance</Button></>
          )}
        </Card>
      )}
      {v.cleared && v.clearanceNote && <Alert tone="success">Regulatory clearance recorded: {v.clearanceNote}</Alert>}
      <div className="cz-grid cz-grid-4" style={{ margin: '0 0 20px' }}>
        <Kpi label="Promoters" value={v.interests.filter((i) => i.status === 'approved').length} />
        <Kpi label="Requests" value={v.interests.filter((i) => i.status === 'pending').length} />
        <Kpi label="Buyers registered" value={v.sales.leads} />
        <Kpi label="Won" value={`₹${Math.round(v.sales.wonValue / 100).toLocaleString('en-IN')}`} accent hint={`${v.sales.won} sale${v.sales.won === 1 ? '' : 's'}`} />
      </div>
      <div className="cz-grid cz-grid-2" style={{ alignItems: 'start' }}>
        <Card title="About">
          <p style={{ marginTop: 0 }}>{v.summary}</p>
          <DescriptionList items={[['Sector', sectorName(v.sector)], ['Run by', v.company ?? 'Unite Group'], ['Partners can', v.roles.map((r) => VENTURE_ROLE_LABELS[r]).join(', ')]]} />
          <Select label="Stage" value={v.stage} onChange={(e) => save.run({ stage: e.target.value })} options={VENTURE_STAGES.map((s) => ({ value: s, label: VENTURE_STAGE_LABELS[s] }))} />
          <div className="cz-stack" style={{ gap: 6, marginTop: 14 }} data-testid="venture-features">
            <strong>App features</strong>
            <p className="cz-muted" style={{ margin: 0 }}>{v.featuresEnabled
              ? `On. The ${v.name} page shows its live listings and app features.`
              : `Off. The ${v.name} page is a microsite only: what it is and how to get in touch. Live listings and app features stay hidden until the app is ready. Quote, dealer, register and listing forms still work.`}</p>
            <div><Button size="sm" variant={v.featuresEnabled ? 'secondary' : 'accent'} loading={save.pending} onClick={() => save.run({ featuresEnabled: !v.featuresEnabled })}>{v.featuresEnabled ? 'Turn app features off' : 'Turn app features on'}</Button></div>
          </div>
        </Card>
        <Card title="Offers for this business" actions={v.open ? <Link href={`/offers/new?venture=${v.id}`} className="cz-btn cz-btn-secondary cz-btn-sm">New offer</Link> : undefined}>
          {!v.offers.length ? <p className="cz-muted" style={{ margin: 0 }}>No offers yet.{v.open ? ' Send one to approved promoters or to any group of partners.' : ''}</p> : (
            <ul className="cz-pick-list">{v.offers.map((o) => <li key={o.id} className="cz-row" style={{ justifyContent: 'space-between' }}><Link href={`/offers/${o.id}`}>{o.title}</Link><StatusBadge status={o.status} /></li>)}</ul>
          )}
        </Card>
      </div>
      <Card title="Website enquiries" className="cz-mt" actions={<a href={`${process.env.NEXT_PUBLIC_WEB_URL ?? 'http://localhost:3000'}/businesses/${v.slug}`} target="_blank" rel="noopener noreferrer" className="cz-btn cz-btn-ghost cz-btn-sm">Public page</a>}>
        {!v.enquiries?.length ? <EmptyState icon="inbox" title="No enquiries from the public page yet" /> : <ul className="cz-review-list">{v.enquiries.map((e) => <EnquiryItem key={e.id} e={e} ventureId={v.id} onDone={q.reload} canConvert={!!v.groupCompanyOrgId} />)}</ul>}
      </Card>
      <Card title="Partners who want to promote it">
        {!v.interests.length ? <EmptyState icon="users" title="No requests yet" /> : <ul className="cz-review-list">{v.interests.map((i) => <InterestItem key={i.id} i={i} ventureId={v.id} onDone={q.reload} />)}</ul>}
      </Card>
    </div>
  );
}

function InterestItem({ i, ventureId, onDone }: { i: Interest; ventureId: string; onDone: () => void }) {
  const [note, setNote] = useState('');
  const m = useMutation(async (decision: 'approved' | 'declined') => { await api.post(`/admin/ventures/${ventureId}/interests/${i.id}/decide`, { decision, note }); onDone(); return decision; });
  return (
    <li className="cz-card cz-review" data-interest={i.partner}>
      <div className="cz-review-head"><div><strong>{i.partner}</strong> <span className="cz-muted" style={{ fontSize: 13 }}>· {levelLabel(i.level)}{i.city ? ` · ${i.city}` : ''}</span></div><StatusBadge status={i.status === 'approved' ? 'active' : i.status} label={INTEREST[i.status]} /></div>
      <span className="cz-muted" style={{ fontSize: 13 }}>{i.roles.map((r) => VENTURE_ROLE_LABELS[r]).join(' · ')}{i.regions.length ? ` · ${i.regions.map(regionLabel).join(', ')}` : ''}</span>
      <p style={{ margin: '4px 0', whiteSpace: 'pre-line' }}>{i.message}</p>
      {i.decisionNote && <p className="cz-muted" style={{ margin: 0 }}>Note: {i.decisionNote}</p>}
      {i.status === 'pending' && (
        <div className="cz-inset">
          {m.error && <Alert tone="danger">{m.error}</Alert>}
          <TextArea label={`Note to ${i.partner}`} value={note} onChange={(e) => setNote(e.target.value)} />
          <div className="cz-row"><Button variant="accent" disabled={note.trim().length < 5} loading={m.pending} onClick={() => m.run('approved')}>Approve as promoter</Button><Button variant="secondary" disabled={note.trim().length < 5} onClick={() => m.run('declined')}>Decline</Button></div>
        </div>
      )}
    </li>
  );
}

const KIND: Record<string, string> = { customer: 'Wants to use it', partner: 'Wants to partner', interest: 'Notify at launch' };
function EnquiryItem({ e, ventureId, onDone, canConvert }: { e: Enquiry; ventureId: string; onDone: () => void; canConvert: boolean }) {
  const conv = useMutation(async () => { await api.post(`/admin/ventures/${ventureId}/enquiries/${e.id}/convert`, {}); onDone(); return true; });
  const m = useMutation(async (status: 'open' | 'handled') => { await api.post(`/admin/ventures/${ventureId}/enquiries/${e.id}/status`, { status }); onDone(); return status; });
  return (
    <li data-enquiry={e.reference}>
      <div className="cz-row" style={{ justifyContent: 'space-between', gap: 8, flexWrap: 'wrap' }}>
        <strong>{e.name}{e.organization ? ` · ${e.organization}` : ''}</strong>
        <StatusBadge status={e.status} tone={e.status === 'handled' ? 'success' : 'info'} label={e.status === 'handled' ? 'Handled' : 'Open'} />
      </div>
      <p className="cz-muted" style={{ margin: '2px 0 6px', fontSize: 13 }}>{e.reference} · {KIND[e.kind ?? ''] ?? 'Enquiry'} · {new Date(e.createdAt).toLocaleDateString('en-IN')}{e.city ? ` · ${e.city}` : ''}</p>
      {e.introducedBy && <p style={{ margin: '0 0 6px', fontSize: 13.5 }}><StatusBadge status="introduced" tone="info" label="Partner link" /> Introduced by {e.introducedBy}</p>}
      {e.details?.request && <p style={{ margin: '0 0 6px', fontSize: 13.5 }} data-enquiry-request><StatusBadge status="request" tone="success" label={e.details.request.intentLabel} /> {[e.details.request.quantity ? `${e.details.request.quantity} ${e.details.request.unit}` : null, e.details.request.feedstock, e.details.request.state].filter(Boolean).join(' · ')}</p>}
      {e.details?.item && <p style={{ margin: '0 0 6px', fontSize: 13.5 }} data-enquiry-item><StatusBadge status="item" tone="info" label={({ capacity: 'Capacity listing', offer: 'Business offer', energy: 'Energy project', product: 'Product' } as Record<string, string>)[e.details.item.type] ?? 'Listing'} /> {e.details.item.title} <span className="cz-muted">— the listing’s owner was told a visitor asked (no contact details)</span></p>}
      {e.details?.projectName && <p style={{ margin: '0 0 6px', fontSize: 13.5 }}><StatusBadge status="visit" tone="warning" label={e.details.visitDate ? 'Site visit' : 'Project'} /> {e.details.projectName}{e.details.visitDate ? ` · preferred ${new Date(e.details.visitDate).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })}` : ''}</p>}
      <p style={{ margin: '0 0 6px' }}>{e.message}</p>
      <p style={{ margin: 0, fontSize: 13.5 }}><a href={`mailto:${e.email}`}>{e.email}</a>{e.phone ? <> · <a href={`tel:${e.phone.replace(/\s/g, '')}`}>{e.phone}</a></> : null}</p>
      {m.error && <Alert tone="danger">{m.error}</Alert>}
      {conv.error && <Alert tone="danger">{conv.error}</Alert>}
      <div className="cz-row" style={{ marginTop: 8, gap: 8, flexWrap: 'wrap' }}>
        {e.crmDealId ? <StatusBadge status="in_crm" tone="success" label="In CRM pipeline" /> : canConvert && <Button size="sm" loading={conv.pending} onClick={() => conv.run()}>Add to CRM pipeline</Button>}<Button size="sm" variant={e.status === 'handled' ? 'ghost' : 'secondary'} loading={m.pending} onClick={() => m.run(e.status === 'handled' ? 'open' : 'handled')}>{e.status === 'handled' ? 'Reopen' : 'Mark handled'}</Button></div>
    </li>
  );
}
