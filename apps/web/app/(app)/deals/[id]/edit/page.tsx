'use client';
import { useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { DEAL_FILE_ACCESS, DEAL_FILE_KINDS, SECURITY_KINDS, defaultFileAccess } from '@collabiz/types';
import { Alert, Button, ButtonLink, Card, Checkbox, LoadingState, PageHeader, Select, TextArea, TextInput } from '@collabiz/ui';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';
import { fileSize, rupees, type Dashboard } from '@/components/DealRoom';

type Sec = { kind: string; detail: string; value: string };
type Src = { label: string; url: string };
const num = (s: string) => (s.trim() === '' ? NaN : Math.round(Number(s.replace(/[,\s₹]/g, ''))));

/** Deal dashboard editor, for the owner's admins and the Unite team. */
export default function EditDealDashboard() {
  const { id } = useParams<{ id: string }>();
  const q = useQuery<Dashboard>(`/public/deals/${id}`);
  const [roi, setRoi] = useState({ investment: '', monthlyRevenue: '', monthlyCost: '', startMonth: '0', horizonMonths: '36', basis: '' });
  const [noRoi, setNoRoi] = useState(false);
  const [secs, setSecs] = useState<Sec[]>([]);
  const [market, setMarket] = useState({ size: '', demand: '', competition: '', location: '' });
  const [sources, setSources] = useState<Src[]>([]);
  const [videos, setVideos] = useState<{ title: string; url: string }[]>([]);
  const [expertOn, setExpertOn] = useState(true);
  const [loaded, setLoaded] = useState(false);
  const [file, setFile] = useState<File | null>(null);
  const [meta, setMeta] = useState({ kind: 'presentation', title: '', access: '' });

  useEffect(() => {
    const d = q.data; if (!d || loaded) return;
    if (d.roi) setRoi({ investment: String(d.roi.investment), monthlyRevenue: String(d.roi.monthlyRevenue), monthlyCost: String(d.roi.monthlyCost), startMonth: String(d.roi.startMonth), horizonMonths: String(d.roi.horizonMonths), basis: d.roi.basis });
    setNoRoi(!d.roi && !!d.updatedAt); // ticked only when the dashboard was saved without figures
    setSecs(d.securities.map((s) => ({ kind: s.kind, detail: s.detail, value: s.value ?? '' })));
    if (d.market) { setMarket({ size: d.market.size ?? '', demand: d.market.demand ?? '', competition: d.market.competition ?? '', location: d.market.location ?? '' }); setSources(d.market.sources.map((s) => ({ label: s.label, url: s.url ?? '' }))); }
    setVideos(d.videos); setExpertOn(d.expert.available); setLoaded(true);
  }, [q.data, loaded]);

  const save = useMutation(async () => {
    const m = Object.fromEntries(Object.entries(market).filter(([, v]) => v.trim()));
    const body = {
      roi: noRoi ? null : { investment: num(roi.investment), monthlyRevenue: num(roi.monthlyRevenue), monthlyCost: num(roi.monthlyCost), startMonth: num(roi.startMonth) || 0, horizonMonths: num(roi.horizonMonths) || 36, basis: roi.basis },
      securities: secs.filter((s) => s.detail.trim()).map((s) => ({ kind: s.kind, detail: s.detail, ...(s.value.trim() ? { value: s.value } : {}) })),
      market: Object.keys(m).length || sources.some((s) => s.label.trim()) ? { ...m, sources: sources.filter((s) => s.label.trim()).map((s) => ({ label: s.label, ...(s.url.trim() ? { url: s.url } : {}) })) } : null,
      videos: videos.filter((v) => v.url.trim()), expertAvailable: expertOn,
    };
    const d = await api.request<Dashboard>('PUT', `/deals/${id}/dashboard`, body); q.setData(d); return true;
  });
  const check = useMutation(async () => { const d = await api.post<Dashboard>(`/deals/${id}/dashboard/roi-check`, {}); q.setData(d); return true; });
  const upload = useMutation(async () => {
    const fd = new FormData(); if (file) fd.append('file', file); fd.append('kind', meta.kind); fd.append('title', meta.title); if (meta.access) fd.append('access', meta.access);
    await api.upload(`/deals/${id}/files`, fd); setFile(null); setMeta({ ...meta, title: '' }); q.reload(); return true;
  });
  const remove = useMutation(async (fileId: string) => { await api.delete(`/deals/${id}/files/${fileId}`); q.reload(); return true; });

  if (!q.data && q.loading) return <div className="cz-container cz-section"><LoadingState /></div>;
  if (q.error || !q.data) return <div className="cz-container cz-section"><ApiErrorView error={q.error} onRetry={q.reload} /></div>;
  const d = q.data;
  if (!d.viewer.canEdit) return <div className="cz-container cz-section"><Alert tone="warning">Only an admin of the business that owns this deal, or the Unite team, can edit its dashboard. <Link href={`/deals/${id}`}>Back to the deal</Link></Alert></div>;
  const fe = save.fieldErrors;
  const r = { inv: num(roi.investment), rev: num(roi.monthlyRevenue), cost: num(roi.monthlyCost) };
  const files = [...d.documents.map((x) => ({ id: x.id, title: x.title, label: `${x.kindLabel} · ${fileSize(x.size)} · ${x.accessLabel}` })), ...d.media.map((x) => ({ id: x.id, title: x.title, label: 'Picture · Anyone' }))];

  return (
    <div className="cz-page cz-dr-vars" data-deal-editor>
      <div className="cz-hero cz-hero-photo cz-hero-compact" data-palette="navy"><img className="cz-hero-img" src="/photos/deal-handshake.webp" alt="" aria-hidden />
        <PageHeader title={`Deal dashboard · ${d.title}`} breadcrumb="Business deals" actions={<ButtonLink href={`/deals/${id}`} variant="secondary">View the dashboard</ButtonLink>} /></div>
      <div className="cz-container cz-stack" style={{ gap: 16, paddingBottom: 48 }}>
        {save.error && <Alert tone="danger">{save.error}</Alert>}
        {save.data && !save.pending && <Alert tone="success">Dashboard saved. <Link href={`/deals/${id}`}>See how it looks</Link>.</Alert>}

        <Card title="Return on investment" subtitle="Your own figures in rupees. The chart and payback are worked out from them; say where they come from. Changing them clears the Unite team’s check.">
          {d.regulated ? <Alert tone="info">Return projections are not shown for sales, acquisitions or investments.</Alert> : (<div className="cz-stack" style={{ gap: 10 }} data-form="roi">
            <Checkbox label="No return figures for this deal" checked={noRoi} onChange={(e) => setNoRoi(e.target.checked)} />
            {!noRoi && (<>
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
                <TextInput label="Investment (₹)" inputMode="numeric" value={roi.investment} onChange={(e) => setRoi({ ...roi, investment: e.target.value })} error={fe['roi.investment']} hint={r.inv > 0 ? rupees(r.inv) : undefined} />
                <TextInput label="Monthly revenue (₹)" inputMode="numeric" value={roi.monthlyRevenue} onChange={(e) => setRoi({ ...roi, monthlyRevenue: e.target.value })} error={fe['roi.monthlyRevenue']} hint={r.rev >= 0 ? rupees(r.rev) : undefined} />
                <TextInput label="Monthly costs (₹)" inputMode="numeric" value={roi.monthlyCost} onChange={(e) => setRoi({ ...roi, monthlyCost: e.target.value })} error={fe['roi.monthlyCost']} hint={r.cost >= 0 ? rupees(r.cost) : undefined} />
              </div>
              <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
                <TextInput label="Months to set up (no earnings)" inputMode="numeric" value={roi.startMonth} onChange={(e) => setRoi({ ...roi, startMonth: e.target.value })} error={fe['roi.startMonth']} />
                <TextInput label="Months the chart covers" inputMode="numeric" value={roi.horizonMonths} onChange={(e) => setRoi({ ...roi, horizonMonths: e.target.value })} error={fe['roi.horizonMonths']} hint="12 to 120" />
              </div>
              <TextArea label="Where these figures come from" rows={2} value={roi.basis} onChange={(e) => setRoi({ ...roi, basis: e.target.value })} error={fe['roi.basis']} placeholder="For example: average of our 14 running stores, FY 2025-26" />
              {d.roi && (d.roi.checked ? <p className="cz-muted" style={{ margin: 0 }}>Checked by {d.roi.checked.by}.</p>
                : <div><Button size="sm" variant="secondary" loading={check.pending} onClick={() => check.run()} data-roi-check>Mark figures as checked (Unite team)</Button>{check.error && <Alert tone="danger">{check.error}</Alert>}</div>)}
            </>)}
          </div>)}
        </Card>

        <Card title="Securities and protections" subtitle="What protects a partner’s money: deposit, bank guarantee, escrow, buy-back …">
          <div className="cz-stack" style={{ gap: 10 }} data-form="securities">
            {secs.map((s, i) => (
              <div key={i} className="cz-row" style={{ gap: 8, flexWrap: 'wrap', alignItems: 'flex-end' }}>
                <Select label="Kind" value={s.kind} onChange={(e) => setSecs(secs.map((x, j) => (j === i ? { ...x, kind: e.target.value } : x)))} options={SECURITY_KINDS.map((k) => ({ value: k.code, label: k.label }))} />
                <TextInput label="Details" value={s.detail} onChange={(e) => setSecs(secs.map((x, j) => (j === i ? { ...x, detail: e.target.value } : x)))} />
                <TextInput label="Amount (optional)" value={s.value} onChange={(e) => setSecs(secs.map((x, j) => (j === i ? { ...x, value: e.target.value } : x)))} />
                <Button size="sm" variant="ghost" onClick={() => setSecs(secs.filter((_, j) => j !== i))}>Remove</Button>
              </div>
            ))}
            <div><Button size="sm" variant="secondary" onClick={() => setSecs([...secs, { kind: 'refundable_deposit', detail: '', value: '' }])}>Add a protection</Button></div>
          </div>
        </Card>

        <Card title="Market study" subtitle="Write only what you can support, and name your sources.">
          <div className="cz-stack" style={{ gap: 10 }} data-form="market">
            <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
              <TextArea label="Market size" rows={3} value={market.size} onChange={(e) => setMarket({ ...market, size: e.target.value })} />
              <TextArea label="Demand" rows={3} value={market.demand} onChange={(e) => setMarket({ ...market, demand: e.target.value })} />
            </div>
            <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
              <TextArea label="Competition" rows={3} value={market.competition} onChange={(e) => setMarket({ ...market, competition: e.target.value })} />
              <TextArea label="Location" rows={3} value={market.location} onChange={(e) => setMarket({ ...market, location: e.target.value })} />
            </div>
            {sources.map((s, i) => (
              <div key={i} className="cz-row" style={{ gap: 8, flexWrap: 'wrap', alignItems: 'flex-end' }}>
                <TextInput label="Source" value={s.label} onChange={(e) => setSources(sources.map((x, j) => (j === i ? { ...x, label: e.target.value } : x)))} />
                <TextInput label="Link (optional)" value={s.url} placeholder="https://" onChange={(e) => setSources(sources.map((x, j) => (j === i ? { ...x, url: e.target.value } : x)))} />
                <Button size="sm" variant="ghost" onClick={() => setSources(sources.filter((_, j) => j !== i))}>Remove</Button>
              </div>
            ))}
            <div><Button size="sm" variant="secondary" onClick={() => setSources([...sources, { label: '', url: '' }])}>Add a source</Button></div>
          </div>
        </Card>

        <Card title="Videos and expert advice">
          <div className="cz-stack" style={{ gap: 10 }} data-form="videos">
            {videos.map((v, i) => (
              <div key={i} className="cz-row" style={{ gap: 8, flexWrap: 'wrap', alignItems: 'flex-end' }}>
                <TextInput label="Video title" value={v.title} onChange={(e) => setVideos(videos.map((x, j) => (j === i ? { ...x, title: e.target.value } : x)))} />
                <TextInput label="YouTube or Vimeo link" value={v.url} onChange={(e) => setVideos(videos.map((x, j) => (j === i ? { ...x, url: e.target.value } : x)))} />
                <Button size="sm" variant="ghost" onClick={() => setVideos(videos.filter((_, j) => j !== i))}>Remove</Button>
              </div>
            ))}
            <div><Button size="sm" variant="secondary" onClick={() => setVideos([...videos, { title: '', url: '' }])}>Add a video</Button></div>
            <Checkbox label="Businesses may book an online session with the Unite team about this deal" checked={expertOn} onChange={(e) => setExpertOn(e.target.checked)} />
          </div>
        </Card>

        <div><Button loading={save.pending} onClick={() => save.run()} data-save-dashboard>Save dashboard</Button></div>

        <Card title="Documents vault and pictures" subtitle="PDF, PNG, JPEG or WEBP, up to 15 MB. Agreements and financials open only after you accept a business’s interest.">
          <form className="cz-stack" style={{ gap: 10 }} data-form="deal-file" onSubmit={(e) => { e.preventDefault(); upload.run(); }} noValidate>
            {upload.error && <Alert tone="danger">{upload.error}</Alert>}
            <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
              <Select label="Kind" value={meta.kind} onChange={(e) => setMeta({ ...meta, kind: e.target.value, access: '' })} options={DEAL_FILE_KINDS.map((k) => ({ value: k.code, label: k.label }))} />
              <TextInput label="Title" value={meta.title} onChange={(e) => setMeta({ ...meta, title: e.target.value })} error={upload.fieldErrors.title} />
              <Select label="Who can open it" value={meta.access || defaultFileAccess(meta.kind)} onChange={(e) => setMeta({ ...meta, access: e.target.value })}
                options={Object.entries(DEAL_FILE_ACCESS).filter(([k]) => meta.kind !== 'agreement' || k !== 'public').map(([value, label]) => ({ value, label }))} />
            </div>
            <input type="file" aria-label="File" accept="application/pdf,image/png,image/jpeg,image/webp" onChange={(e) => setFile(e.target.files?.[0] ?? null)} />
            <div><Button type="submit" loading={upload.pending} disabled={!file || meta.title.trim().length < 2}>Add file</Button></div>
          </form>
          {remove.error && <Alert tone="danger">{remove.error}</Alert>}
          <ul className="cz-dr-list" style={{ marginTop: 14 }}>
            {files.map((f) => <li key={f.id} className="cz-dr-doc" data-edit-file={f.title}><i aria-hidden>📄</i><div><strong>{f.title}</strong><small>{f.label}</small></div><Button size="sm" variant="ghost" onClick={() => remove.run(f.id)}>Remove</Button></li>)}
          </ul>
        </Card>
      </div>
    </div>
  );
}
