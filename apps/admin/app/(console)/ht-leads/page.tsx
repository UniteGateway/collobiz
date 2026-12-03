'use client';
/**
 * HT leads (confidential) — Unite administrators set the module password, give named people access by role and circle,
 * import the DISCOM HT file, set the segment rules and tariffs, read the access log and, when the data is no longer
 * needed, delete it. Importing and deleting need the password as well.
 */
import { useState } from 'react';
import { Alert, Button, Card, EmptyState, LoadingState, Select, TextInput } from '@collabiz/ui';
import { DEFAULT_HT_SETTINGS, HT_CATEGORY_ROMAN, type HtSettings } from '@collabiz/types';
import { BannerHeader } from '@/components/Banner';
import { ApiErrorView } from '@/components/Screen';
import { api, getHtUnlock, setHtUnlock } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Grant { id: string; userId: string; name: string; email: string; role: string; circles: string[]; expiresAt: string | null; createdAt: string }
interface Batch { id: string; fileName: string; source: string; rows: number; added: number; updated: number; rejected: number; createdAt: string }
interface Overview { passwordSet: boolean; passwordSetAt: string | null; settings: HtSettings; consumers: number; batches: Batch[]; grants: Grant[] }
interface Log { id: string; name: string; action: string; consumerId: string | null; detail: Record<string, unknown> | null; ip: string | null; createdAt: string }
const when = (d: string | null) => (d ? new Date(d).toLocaleString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : '—');
const numOrNull = (v: string) => (v.trim() === '' ? null : Number(v));

export default function HtLeadsAdmin() {
  const o = useQuery<Overview>('/admin/ht');
  const log = useQuery<Log[]>('/admin/ht/log');
  const act = useMutation(async (fn: () => Promise<unknown>) => { const r = await fn(); o.reload(); log.reload(); return r; });
  const [pw, setPw] = useState(''); const [pw2, setPw2] = useState('');
  const [g, setG] = useState({ email: '', role: 'agent', circles: '', expires: '' });
  const [unlockPw, setUnlockPw] = useState(''); const [unlocked, setUnlocked] = useState(false);
  const [file, setFile] = useState<File | null>(null); const [source, setSource] = useState('TG SPDCL HT consumer list');
  const [result, setResult] = useState<string | null>(null);
  const [s, setS] = useState<HtSettings | null>(null);
  const [confirm, setConfirm] = useState('');
  const settings = s ?? o.data?.settings ?? DEFAULT_HT_SETTINGS;
  const setK = <K extends keyof HtSettings>(k: K, v: HtSettings[K]) => setS({ ...settings, [k]: v });

  const unlock = () => act.run(async () => { const r = await api.post<{ token: string }>('/ht/unlock', { password: unlockPw }); setHtUnlock(r.token); setUnlockPw(''); setUnlocked(true); });
  const upload = () => act.run(async () => {
    const fd = new FormData(); fd.append('file', file!); fd.append('source', source);
    const r = await api.upload<{ rows: number; added: number; updated: number; rejected: number }>('/admin/ht/import', fd);
    setResult(`${r.rows} rows read · ${r.added} added · ${r.updated} updated · ${r.rejected} rejected (no service number or name)`); setFile(null);
  });
  const isUnlocked = unlocked || !!getHtUnlock();

  if (o.error) return <ApiErrorView error={o.error} onRetry={o.reload} />;
  if (!o.data) return <LoadingState />;
  const d = o.data;
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="HT leads · confidential" description="DISCOM HT consumer data for the Unite Solar team. Two locks: a grant here and the module password. Names, addresses, phone numbers and e-mails are encrypted; contacts are masked until someone gives a reason, and every view is logged. There is no bulk export." />
      <Alert tone="warning" title="Use of this data">Use it only for the purpose for which Unite is authorised to hold it, and keep the password off chat groups. Delete the data when it is no longer needed (bottom of this page).</Alert>
      {act.error && <Alert tone="danger">{act.error}</Alert>}

      <Card title="1. Module password" subtitle={d.passwordSet ? `Set ${when(d.passwordSetAt)}. Changing it signs everyone out of HT leads.` : 'Not set — nobody can open HT leads until you set it.'}>
        <div className="cz-row" style={{ gap: 10, alignItems: 'flex-end', flexWrap: 'wrap' }}>
          <TextInput label="New password (12+ characters)" type="password" autoComplete="new-password" value={pw} onChange={(e) => setPw(e.target.value)} />
          <TextInput label="Repeat" type="password" autoComplete="new-password" value={pw2} onChange={(e) => setPw2(e.target.value)} error={pw2 && pw !== pw2 ? 'Does not match' : undefined} />
          <Button disabled={pw.length < 12 || pw !== pw2 || act.pending} onClick={() => act.run(async () => { await api.put('/admin/ht/password', { password: pw }); setPw(''); setPw2(''); setHtUnlock(null); setUnlocked(false); })}>{d.passwordSet ? 'Change password' : 'Set password'}</Button>
        </div>
        <p className="cz-muted" style={{ fontSize: 12.5 }}>Give the password to people in person or by phone. Only its scrypt hash is stored.</p>
      </Card>

      <Card title="2. Who has access" subtitle="The person must have a COLLABIZ account. Viewer: browse only. Agent: visits, proposals and contacts for their own leads. Manager: everything in their circles, assigns leads.">
        <div className="cz-row" style={{ gap: 10, alignItems: 'flex-end', flexWrap: 'wrap' }}>
          <TextInput label="E-mail" type="email" value={g.email} onChange={(e) => setG({ ...g, email: e.target.value })} />
          <Select label="Role" value={g.role} onChange={(e) => setG({ ...g, role: e.target.value })} options={[{ value: 'viewer', label: 'Viewer' }, { value: 'agent', label: 'Agent' }, { value: 'manager', label: 'Manager' }]} />
          <TextInput label="Circles (comma separated, empty = all)" value={g.circles} onChange={(e) => setG({ ...g, circles: e.target.value })} />
          <TextInput label="Access ends (optional)" type="date" value={g.expires} onChange={(e) => setG({ ...g, expires: e.target.value })} />
          <Button disabled={!g.email || act.pending} onClick={() => act.run(async () => { await api.post('/admin/ht/grants', { email: g.email.trim(), role: g.role, circles: g.circles.split(',').map((c) => c.trim().toUpperCase()).filter(Boolean), ...(g.expires ? { expiresAt: new Date(`${g.expires}T23:59:59+05:30`).toISOString() } : {}) }); setG({ email: '', role: 'agent', circles: '', expires: '' }); })}>Give access</Button>
        </div>
        {!d.grants.length ? <EmptyState title="Nobody has access yet" /> : (
          <div className="vai-scroll"><table className="vai-table">
            <thead><tr><th>Person</th><th>Role</th><th>Circles</th><th>Since</th><th>Ends</th><th /></tr></thead>
            <tbody>{d.grants.map((x) => (
              <tr key={x.id}><td><strong>{x.name}</strong><br /><small className="cz-muted">{x.email}</small></td><td>{x.role}</td><td>{x.circles.join(', ') || 'All'}</td><td>{when(x.createdAt)}</td><td>{when(x.expiresAt)}</td>
                <td><Button size="sm" variant="secondary" onClick={() => act.run(() => api.post(`/admin/ht/grants/${x.id}/revoke`))}>Remove</Button></td></tr>))}</tbody>
          </table></div>
        )}
      </Card>

      <Card title="3. Import the HT file" subtitle={`${d.consumers.toLocaleString('en-IN')} consumers on this server. Columns: SCNO, NAME, CAT, VOLTAGE, CMD, SERV_TYPE, INDUSTY_TYPE, ENERGY_SALES, DEMAND, ADDRESS, PHONENO, EMAILID, CIR_NAME, DIV_NAME, SEC_NAME. Re-importing updates rows by service number and keeps visit data.`}>
        {!isUnlocked ? (
          <div className="cz-row" style={{ gap: 10, alignItems: 'flex-end', flexWrap: 'wrap' }}>
            <TextInput label="Module password (to import or delete)" type="password" autoComplete="off" value={unlockPw} onChange={(e) => setUnlockPw(e.target.value)} />
            <Button disabled={!unlockPw || !d.passwordSet || act.pending} onClick={() => unlock()}>Unlock</Button>
          </div>
        ) : (
          <div className="cz-row" style={{ gap: 10, alignItems: 'flex-end', flexWrap: 'wrap' }}>
            <label className="cz-field"><span className="cz-label">File (.xlsx or .csv)</span><input type="file" accept=".xlsx,.csv" onChange={(e) => setFile(e.target.files?.[0] ?? null)} /></label>
            <TextInput label="Source" value={source} onChange={(e) => setSource(e.target.value)} />
            <Button disabled={!file || act.pending} onClick={() => upload()}>Import</Button>
          </div>
        )}
        {result && <Alert tone="success">{result}</Alert>}
        <p className="cz-muted" style={{ fontSize: 12.5 }}>Import on your own server only. Do not upload this file to any other website, chat or AI tool.</p>
        {!!d.batches.length && <ul style={{ fontSize: 13 }}>{d.batches.map((b) => <li key={b.id}>{when(b.createdAt)} · {b.fileName} · {b.source} · {b.rows} rows ({b.added} new, {b.updated} updated, {b.rejected} rejected)</li>)}</ul>}
      </Card>

      <Card title="4. Segments, tariffs and estimates" subtitle="Used to classify every consumer and to build proposals. Fill in tariffs from the current TGERC tariff order — proposals show no savings until they are set.">
        <div className="cz-grid" style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: 10 }}>
          <Select label="ENERGY_SALES column is" value={settings.salesPeriod} onChange={(e) => setK('salesPeriod', e.target.value as HtSettings['salesPeriod'])} options={[{ value: 'monthly', label: 'kWh per month' }, { value: 'annual', label: 'kWh per year' }]} />
          <TextInput label="Open access from CMD (kVA)" inputMode="numeric" value={String(settings.openAccessMinKva)} onChange={(e) => setK('openAccessMinKva', Number(e.target.value) || 0)} />
          <TextInput label="Green open access from (kVA)" inputMode="numeric" value={String(settings.greenOpenAccessMinKva)} onChange={(e) => setK('greenOpenAccessMinKva', Number(e.target.value) || 0)} />
          <TextInput label="Leasing from (kWh a month)" inputMode="numeric" value={String(settings.leasingMinMonthlyKwh)} onChange={(e) => setK('leasingMinMonthlyKwh', Number(e.target.value) || 0)} />
          <Select label="Government consumers" value={settings.leasingGovt ? '1' : '0'} onChange={(e) => setK('leasingGovt', e.target.value === '1')} options={[{ value: '1', label: 'Leasing (no capital budget)' }, { value: '0', label: 'Same rules as others' }]} />
          <TextInput label="Leasing discount on energy charge (%)" inputMode="decimal" value={String(Math.round(settings.leasingDiscount * 100))} onChange={(e) => setK('leasingDiscount', (Number(e.target.value) || 0) / 100)} />
          <TextInput label="Open-access generator tariff (₹/kWh)" inputMode="decimal" value={settings.openAccessTariff == null ? '' : String(settings.openAccessTariff)} onChange={(e) => setK('openAccessTariff', numOrNull(e.target.value))} />
          <TextInput label="Open-access charges (₹/kWh)" inputMode="decimal" value={String(settings.openAccessChargesPerKwh)} onChange={(e) => setK('openAccessChargesPerKwh', Number(e.target.value) || 0)} />
          <TextInput label="Rooftop cap (% of CMD)" inputMode="numeric" value={String(Math.round(settings.rooftopCapOfCmd * 100))} onChange={(e) => setK('rooftopCapOfCmd', (Number(e.target.value) || 0) / 100)} />
          {(['open_access', 'leasing', 'rooftop_epc'] as const).map((k) => <TextInput key={k} label={`Solar share targeted — ${k.replace('_', ' ')} (%)`} inputMode="numeric" value={String(Math.round(settings.offsetShare[k] * 100))} onChange={(e) => setK('offsetShare', { ...settings.offsetShare, [k]: (Number(e.target.value) || 0) / 100 })} />)}
          <TextInput label="Unlock lasts (hours)" inputMode="numeric" value={String(settings.unlockHours)} onChange={(e) => setK('unlockHours', Number(e.target.value) || 1)} />
        </div>
        <h4 style={{ margin: '14px 0 6px' }}>Energy charge and name by category</h4>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 10 }}>
          {Object.entries(HT_CATEGORY_ROMAN).map(([c, roman]) => (
            <div key={c} className="cz-row" style={{ gap: 6, alignItems: 'flex-end' }}>
              <TextInput label={`${roman} name`} value={settings.categoryNames[c] ?? ''} onChange={(e) => setK('categoryNames', { ...settings.categoryNames, [c]: e.target.value })} />
              <TextInput label={`${roman} energy charge (₹/kWh)`} inputMode="decimal" value={settings.tariffByCategory[c] == null ? '' : String(settings.tariffByCategory[c])} onChange={(e) => { const t = { ...settings.tariffByCategory }; const v = numOrNull(e.target.value); if (v == null) delete t[c]; else t[c] = v; setK('tariffByCategory', t); }} />
            </div>
          ))}
        </div>
        <Button style={{ marginTop: 12 }} disabled={!s || act.pending} onClick={() => act.run(async () => { await api.put('/admin/ht/settings', settings); setS(null); setResult('Settings saved'); })}>Save settings</Button>
      </Card>

      <Card title="5. Access log" subtitle="Every unlock, list, view, contact reveal, visit, proposal, import and change. It cannot be edited or deleted." flush>
        {log.error ? <ApiErrorView error={log.error} onRetry={log.reload} /> : !log.data ? <LoadingState /> : !log.data.length ? <EmptyState title="Nothing yet" /> : (
          <div className="vai-scroll" style={{ maxHeight: 420 }}><table className="vai-table">
            <thead><tr><th>When</th><th>Who</th><th>Action</th><th>Detail</th><th>IP</th></tr></thead>
            <tbody>{log.data.map((l) => <tr key={l.id} data-action={l.action}><td>{when(l.createdAt)}</td><td>{l.name}</td><td>{l.action.replace('_', ' ')}</td><td style={{ fontSize: 12, maxWidth: 420, overflowWrap: 'anywhere' }}>{l.detail ? JSON.stringify(l.detail) : ''}{l.consumerId ? ` · consumer ${l.consumerId.slice(0, 8)}` : ''}</td><td style={{ fontSize: 12 }}>{l.ip ?? ''}</td></tr>)}</tbody>
          </table></div>
        )}
      </Card>

      <Card title="6. Delete all HT data" subtitle="Removes every consumer, visit and proposal from this server. The access log stays. Needs the module password (step 3).">
        <div className="cz-row" style={{ gap: 10, alignItems: 'flex-end', flexWrap: 'wrap' }}>
          <TextInput label="Type DELETE ALL HT DATA" value={confirm} onChange={(e) => setConfirm(e.target.value)} />
          <Button variant="danger" disabled={confirm !== 'DELETE ALL HT DATA' || !isUnlocked || act.pending} onClick={() => act.run(async () => { const r = await api.post<{ deleted: number }>('/admin/ht/purge', { confirm }); setConfirm(''); setResult(`${r.deleted} consumer records deleted`); })}>Delete</Button>
        </div>
      </Card>
    </div>
  );
}
