'use client';
import { useState } from 'react';
import Link from 'next/link';
import { BannerHeader } from '@/components/Banner';
import { Alert, Button, Card, EmptyState, LoadingState, Select, StatusBadge, TextArea, TextInput } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Source { id: string; name: string; url: string; kind: string; owner: string; enabled: boolean; approvalNote: string | null; lastRunAt: string | null; lastResult: string | null }
interface Data { sources: Source[]; companies: { id: string; name: string }[] }
const KIND: Record<string, string> = { government_notice: 'Government or public notice board', company_page: 'Company “dealers / partners wanted” page' };

/** Deal agent: the public pages it may read. It drafts deals into Business deals for a person to check; it never publishes. */
export default function DealAgent() {
  const q = useQuery<Data>('/admin/deal-sources');
  const [f, setF] = useState({ name: '', url: '', kind: 'government_notice', ownerOrgId: '', approvalNote: '' });
  const set = (k: keyof typeof f) => (e: { target: { value: string } }) => setF({ ...f, [k]: e.target.value });
  const add = useMutation(async () => { await api.request('POST', '/admin/deal-sources', f); setF({ ...f, name: '', url: '', approvalNote: '' }); q.reload(); return true; });
  const toggle = useMutation(async (id: string, enabled: boolean) => { await api.request('PATCH', `/admin/deal-sources/${id}`, { enabled }); q.reload(); return true; });
  const run = useMutation(async (id: string) => { const r = await api.request<{ result: string }>('POST', `/admin/deal-sources/${id}/run`, {}); q.reload(); return r; });
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="Deal agent" description="Public pages the agent may read for business deals: government notice boards and companies’ “dealers or franchise partners wanted” pages. It honours each site’s robots.txt, reads one page per run, and only drafts. Every draft waits in Business deals until a person checks the source and approves it." />
      <Card title="Add a source" subtitle="Add only pages whose terms allow automated reading. A new source stays off until someone turns it on.">
        <form data-form="deal-source" className="cz-stack" style={{ gap: 8 }} onSubmit={(e) => { e.preventDefault(); add.run(); }} noValidate>
          {add.error && <Alert tone="danger">{add.error}</Alert>}
          <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
            <TextInput label="Name" value={f.name} onChange={set('name')} error={add.fieldErrors.name} />
            <TextInput label="Page address (RSS feed or web page)" value={f.url} onChange={set('url')} error={add.fieldErrors.url} placeholder="https://" />
          </div>
          <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
            <Select label="Kind of page" value={f.kind} onChange={set('kind')} options={Object.entries(KIND).map(([value, label]) => ({ value, label }))} />
            <Select label="Deals belong to (gets the interest)" value={f.ownerOrgId} onChange={set('ownerOrgId')} placeholder="Choose a Unite Group company" options={(q.data?.companies ?? []).map((c) => ({ value: c.id, label: c.name }))} error={add.fieldErrors.ownerOrgId} />
          </div>
          <TextArea label="Why this page may be read" rows={2} value={f.approvalNote} onChange={set('approvalNote')} error={add.fieldErrors.approvalNote} hint="For example: public notice board; its terms allow reuse" />
          <div><Button type="submit" loading={add.pending} disabled={!f.ownerOrgId}>Add source</Button></div>
        </form>
      </Card>
      {(toggle.error || run.error) && <Alert tone="danger">{toggle.error || run.error}</Alert>}
      {run.data && <Alert tone="success" title="Agent run finished">{run.data.result}. <Link href="/business-offers">Check the drafts</Link>.</Alert>}
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : !q.data.sources.length ? <Card><EmptyState icon="globe" title="No sources yet">Add a public page above.</EmptyState></Card> : (
        q.data.sources.map((s) => (
          <Card key={s.id} title={s.name} subtitle={`${KIND[s.kind] ?? s.kind} · deals go to ${s.owner}`} actions={<StatusBadge status={s.enabled ? 'on' : 'off'} label={s.enabled ? 'On' : 'Off'} tone={s.enabled ? 'success' : 'neutral'} />}>
            <div data-deal-source={s.name} className="cz-stack" style={{ gap: 6 }}>
              <a href={s.url} target="_blank" rel="noopener noreferrer" style={{ wordBreak: 'break-all' }}>{s.url}</a>
              {s.approvalNote && <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>{s.approvalNote}</p>}
              <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>{s.lastRunAt ? `Last run ${new Date(s.lastRunAt).toLocaleString('en-IN')}: ${s.lastResult}` : 'Not run yet.'}</p>
              <div className="cz-row" style={{ gap: 8 }}>
                <Button size="sm" variant={s.enabled ? 'ghost' : 'secondary'} onClick={() => toggle.run(s.id, !s.enabled)}>{s.enabled ? 'Turn off' : 'Turn on'}</Button>
                <Button size="sm" loading={run.pending} disabled={!s.enabled} onClick={() => run.run(s.id)}>Run the agent now</Button>
              </div>
            </div>
          </Card>
        ))
      )}
    </div>
  );
}
