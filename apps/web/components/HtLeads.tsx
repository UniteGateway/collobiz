'use client';
/**
 * Unite Solar — HT consumer leads (confidential). Two locks: a grant from a Unite administrator and the module password.
 * The unlock token lives in this browser tab only. Phone and e-mail stay masked until "Show contact" (logged, with a reason).
 */
import Link from 'next/link';
import { useEffect, useState } from 'react';
import {
  ApiError, HT_CATEGORY_ROMAN, HT_EXISTING_SOLAR, HT_EXISTING_SOLAR_LABELS, HT_LEAD_STATUSES, HT_LEAD_STATUS_LABELS, HT_SEGMENTS, HT_SEGMENT_LABELS, parseLatLng, satelliteLink, tileOf,
  type HtSegment,
} from '@collabiz/types';
import { Alert, Button, EmptyState, Icon, Pagination, Select, Skeleton, TextArea, TextInput } from '@collabiz/ui';
import { ApiErrorView, FormError } from '@/components/Screen';
import { api, getHtUnlock, setHtUnlock } from '@/lib/api';
import { useQuery } from '@/lib/hooks';

export const isLocked = (e: unknown) => e instanceof ApiError && e.status === 423;
const n0 = (v: number | null | undefined) => (v == null ? '—' : Math.round(v).toLocaleString('en-IN'));
const rupees = (v: number | null | undefined) => (v == null ? '—' : `₹${Math.round(v).toLocaleString('en-IN')}`);
const cat = (c: number | null) => (c == null ? '—' : HT_CATEGORY_ROMAN[c] ?? `Cat ${c}`);
const errText = (e: unknown) => (e instanceof ApiError ? e.message : 'Something went wrong — try again');
/** Rough rooftop area a plant needs (shadow-free, about 10 m² per kWp). Labelled as an estimate wherever shown. */
const ROOF_M2_PER_KWP = 10;

interface Status { access: boolean; role: 'viewer' | 'agent' | 'manager' | null; circles: string[]; passwordSet: boolean; unlockHours: number }

/** Lock screen. Children render only once the module is unlocked; a 423 from any child call brings the lock back. */
export function HtGate({ children }: { children: (lock: () => void) => React.ReactNode }) {
  const s = useQuery<Status>('/ht/status');
  const [open, setOpen] = useState(false);
  useEffect(() => { if (getHtUnlock()) setOpen(true); }, []);
  const [pw, setPw] = useState(''); const [busy, setBusy] = useState(false); const [err, setErr] = useState<string | null>(null);
  const lock = () => { void api.post('/ht/lock').catch(() => undefined); setHtUnlock(null); setOpen(false); };
  if (s.error) return <ApiErrorView error={s.error} onRetry={s.reload} />;
  if (!s.data) return <Skeleton height={240} />;
  if (!s.data.access) return <div className="cz-card"><EmptyState icon="lock" title="HT leads are confidential">Access is given by a Unite administrator to named team members, agents and consultants. Ask your Unite manager if you need it.</EmptyState></div>;
  if (!s.data.passwordSet) return <Alert tone="warning" title="Not set up yet">A Unite administrator must set the HT leads password first (Admin → HT leads).</Alert>;
  if (open) return <>{children(lock)}</>;
  const submit = async (e: React.FormEvent) => {
    e.preventDefault(); setBusy(true); setErr(null);
    try { const r = await api.post<{ token: string }>('/ht/unlock', { password: pw }); setHtUnlock(r.token); setPw(''); setOpen(true); }
    catch (x) { setErr(errText(x)); } finally { setBusy(false); }
  };
  return (
    <form className="cz-card cz-ht-lock" onSubmit={submit} aria-label="Unlock HT leads">
      <Icon name="lock" size={28} />
      <h2>Enter the HT leads password</h2>
      <p className="cz-muted">This data is confidential. Every list, view and contact you open is recorded with your name. The unlock lasts {s.data.unlockHours} hours in this browser tab.</p>
      <TextInput label="Password" type="password" autoComplete="off" value={pw} onChange={(e) => setPw(e.target.value)} required />
      <FormError message={err} />
      <Button type="submit" loading={busy}>Unlock</Button>
      <small className="cz-muted">Your access: {s.data.role}{s.data.circles.length ? ` · circles ${s.data.circles.join(', ')}` : ' · all circles'}</small>
    </form>
  );
}

/** Wraps a data error: a 423 relocks the module. */
function DataError({ error, onRetry, lock }: { error: unknown; onRetry: () => void; lock: () => void }) {
  if (isLocked(error)) return <Alert tone="warning" title="Locked">Your HT leads session ended. <Button size="sm" variant="secondary" onClick={lock}>Enter the password again</Button></Alert>;
  return <ApiErrorView error={error} onRetry={onRetry} />;
}

interface Summary { total: number; bySegment: Record<string, number>; byStatus: Record<string, number>; circles: { circle: string | null; count: number }[]; myScheduledVisits: number; lastImport: { at: string; rows: number; source: string } | null; role: string }
interface Row { id: string; name: string; category: number | null; voltageKv: number | null; cmdKva: number | null; govt: boolean; industryType: string | null; monthlyKwh: number | null; circle: string | null; division: string | null; segment: HtSegment; status: string; assignee: string | null; existingSolar: string; located: boolean }

export function HtLeadsHome({ lock }: { lock: () => void }) {
  const [f, setF] = useState<Record<string, string>>({});
  const [page, setPage] = useState(1);
  const set = (k: string, v: string) => { setF((o) => ({ ...o, [k]: v })); setPage(1); };
  const sum = useQuery<Summary>('/ht/summary');
  const q = Object.fromEntries(Object.entries({ ...f, page: String(page) }).filter(([, v]) => v));
  const r = useQuery<{ total: number; page: number; perPage: number; items: Row[] }>('/ht/consumers', q);
  const err = sum.error ?? r.error;
  if (err) return <DataError error={err} onRetry={() => { sum.reload(); r.reload(); }} lock={lock} />;
  const s = sum.data;
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <div className="cz-row cz-no-print" style={{ justifyContent: 'space-between', gap: 8, flexWrap: 'wrap' }}>
        <span className="cz-row" style={{ gap: 8 }}><Link className="cz-btn cz-btn-secondary cz-btn-sm" href="/unite-solar/ht/visits">My visits{s ? ` (${s.myScheduledVisits})` : ''}</Link></span>
        <Button size="sm" variant="secondary" onClick={lock}><Icon name="lock" size={14} /> Lock</Button>
      </div>
      {!s ? <Skeleton height={110} /> : (
        <div className="cz-ht-kpis">
          <button type="button" className="cz-kpi" aria-pressed={!f.segment} onClick={() => set('segment', '')}><small>All HT consumers</small><strong>{n0(s.total)}</strong></button>
          {HT_SEGMENTS.map((k) => <button type="button" key={k} className="cz-kpi" data-seg={k} aria-pressed={f.segment === k} onClick={() => set('segment', f.segment === k ? '' : k)}><small>{HT_SEGMENT_LABELS[k]}</small><strong>{n0(s.bySegment[k] ?? 0)}</strong></button>)}
        </div>
      )}
      {s?.lastImport && <p className="cz-muted" style={{ fontSize: 12, margin: 0 }}>Source: {s.lastImport.source} · {n0(s.lastImport.rows)} rows imported {new Date(s.lastImport.at).toLocaleDateString('en-IN')}. Segments are worked out from contracted demand, consumption and government service using the rules in HT settings.</p>}
      <div className="cz-ht-filters cz-no-print">
        <Select label="Circle" value={f.circle ?? ''} onChange={(e) => set('circle', e.target.value)} options={[{ value: '', label: 'All circles' }, ...(s?.circles ?? []).filter((c) => c.circle).map((c) => ({ value: c.circle!, label: `${c.circle} (${c.count})` }))]} />
        <Select label="Status" value={f.status ?? ''} onChange={(e) => set('status', e.target.value)} options={[{ value: '', label: 'Any status' }, ...HT_LEAD_STATUSES.map((k) => ({ value: k, label: HT_LEAD_STATUS_LABELS[k] }))]} />
        <Select label="Category" value={f.category ?? ''} onChange={(e) => set('category', e.target.value)} options={[{ value: '', label: 'Any category' }, ...Object.entries(HT_CATEGORY_ROMAN).map(([k, v]) => ({ value: k, label: v }))]} />
        <Select label="Existing solar" value={f.existingSolar ?? ''} onChange={(e) => set('existingSolar', e.target.value)} options={[{ value: '', label: 'Any' }, ...HT_EXISTING_SOLAR.map((k) => ({ value: k, label: HT_EXISTING_SOLAR_LABELS[k] }))]} />
        <TextInput label="Min CMD (kVA)" inputMode="numeric" value={f.minCmd ?? ''} onChange={(e) => set('minCmd', e.target.value.replace(/\D/g, ''))} />
        <TextInput label="Industry" value={f.industry ?? ''} onChange={(e) => set('industry', e.target.value)} placeholder="e.g. spinning" />
        <TextInput label="Service number" value={f.scno ?? ''} onChange={(e) => set('scno', e.target.value)} placeholder="Exact SCNO" />
        <label className="cz-check"><input type="checkbox" checked={f.mine === '1'} onChange={(e) => set('mine', e.target.checked ? '1' : '')} /> Assigned to me</label>
      </div>
      {!r.data ? <Skeleton height={320} /> : !r.data.items.length ? <div className="cz-card"><EmptyState title="No consumers match these filters" /></div> : (
        <>
          <div className="cz-table-wrap">
            <table className="cz-table cz-ht-table">
              <caption className="cz-sr-only">HT consumers</caption>
              <thead><tr><th>Consumer</th><th>Category</th><th>CMD (kVA)</th><th>Monthly kWh</th><th>Circle</th><th>Segment</th><th>Solar</th><th>Status</th></tr></thead>
              <tbody>{r.data.items.map((i) => (
                <tr key={i.id} data-ht={i.id}>
                  <td><Link href={`/unite-solar/ht/${i.id}`}><strong>{i.name}</strong></Link><br /><small className="cz-muted">{[i.industryType, i.govt ? 'Government' : null, i.assignee ? `→ ${i.assignee}` : null].filter(Boolean).join(' · ')}</small></td>
                  <td>{cat(i.category)}<br /><small className="cz-muted">{i.voltageKv ? `${i.voltageKv} kV` : ''}</small></td>
                  <td className="cz-num">{n0(i.cmdKva)}</td>
                  <td className="cz-num">{n0(i.monthlyKwh)}</td>
                  <td>{i.circle}<br /><small className="cz-muted">{i.division}</small></td>
                  <td><span className="cz-ht-seg" data-seg={i.segment}>{HT_SEGMENT_LABELS[i.segment]}</span></td>
                  <td><small>{HT_EXISTING_SOLAR_LABELS[i.existingSolar as keyof typeof HT_EXISTING_SOLAR_LABELS] ?? i.existingSolar}</small></td>
                  <td><small>{HT_LEAD_STATUS_LABELS[i.status as keyof typeof HT_LEAD_STATUS_LABELS] ?? i.status}</small></td>
                </tr>))}</tbody>
            </table>
          </div>
          <Pagination page={r.data.page} pageSize={r.data.perPage} total={r.data.total} onPage={setPage} noun="consumers" />
        </>
      )}
    </div>
  );
}

/** Satellite view from coordinates only: tiles from an administrator-configured imagery service, or a link to Google Maps. */
export function SatelliteView({ lat, lng, tileUrl }: { lat: number; lng: number; tileUrl: string | null }) {
  const z = 18; const t = tileOf(lat, lng, z);
  return (
    <div className="cz-ht-sat">
      {tileUrl ? (
        <div className="cz-ht-tiles" aria-label="Satellite image around the site">
          {[-1, 0, 1].flatMap((dy) => [-1, 0, 1].map((dx) => <img key={`${dx}${dy}`} alt="" loading="lazy" referrerPolicy="no-referrer" src={tileUrl.replace('{z}', String(z)).replace('{x}', String(t.x + dx)).replace('{y}', String(t.y + dy))} />))}
          <span className="cz-ht-pin" aria-hidden />
        </div>
      ) : <p className="cz-muted" style={{ fontSize: 13 }}>No imagery service is configured on this server — open the satellite view in Google Maps.</p>}
      <a className="cz-btn cz-btn-secondary cz-btn-sm" href={satelliteLink(lat, lng)} target="_blank" rel="noopener noreferrer">Open satellite view <Icon name="external" size={13} /></a>
    </div>
  );
}

interface Detail {
  id: string; scno: string; name: string; address: string | null; phoneMasked: string; emailMasked: string; hasPhone: boolean; hasEmail: boolean; category: number | null; categoryName: string | null; voltageKv: number | null;
  cmdKva: number | null; govt: boolean; industryType: string | null; energySales: number | null; circle: string | null; division: string | null; section: string | null; lat: number | null; lng: number | null;
  existingSolar: string; existingSolarKw: number | null; roofAreaSqm: number | null; status: string; assignedTo: string | null; assignee: string | null; segment: HtSegment; segmentReasons: string[]; greenOpenAccess: boolean;
  estimate: { monthlyKwh: number | null; annualKwh: number | null; offsetShare: number; kwp: number | null; annualGenerationKwh: number | null; notes: string[] }; yieldKwhPerKwp: number; energyCharge: number | null; salesPeriod: string;
  visits: { id: string; scheduledAt: string; status: string; agent: string; agentUserId: string; notes: string | null; outcome: Record<string, unknown> | null }[];
  proposals: { id: string; segment: HtSegment; createdAt: string; summary: { kwp: number; capex: number | null; year1Saving: number | null; simplePaybackYears: number | null } }[];
  role: 'viewer' | 'agent' | 'manager'; satelliteTileUrl: string | null;
}

export function HtConsumerView({ id, lock }: { id: string; lock: () => void }) {
  const r = useQuery<Detail>(`/ht/consumers/${id}`);
  const team = useQuery<{ id: string; name: string; role: string }[]>('/ht/team');
  const [contact, setContact] = useState<{ phone: string | null; email: string | null } | null>(null);
  const [reason, setReason] = useState(''); const [msg, setMsg] = useState<string | null>(null); const [busy, setBusy] = useState(false);
  const [when, setWhen] = useState(''); const [agent, setAgent] = useState(''); const [notes, setNotes] = useState('');
  const [coords, setCoords] = useState('');
  const [kwp, setKwp] = useState('');
  if (r.error) return <DataError error={r.error} onRetry={r.reload} lock={lock} />;
  const d = r.data;
  if (!d) return <Skeleton height={400} />;
  const can = d.role !== 'viewer';
  const run = async (fn: () => Promise<unknown>, ok?: string) => { setBusy(true); setMsg(null); try { await fn(); if (ok) setMsg(ok); r.reload(); } catch (x) { if (isLocked(x)) lock(); else setMsg(errText(x)); } finally { setBusy(false); } };
  const reveal = () => run(async () => setContact(await api.post(`/ht/consumers/${id}/contact`, { reason })));
  const schedule = () => run(() => api.post(`/ht/consumers/${id}/visits`, { scheduledAt: new Date(when).toISOString(), agentUserId: agent || undefined, notes: notes || undefined }), 'Visit scheduled');
  const saveCoords = () => { const c = parseLatLng(coords); if (!c) { setMsg('Paste coordinates like 17.4401, 78.3489 or a Google Maps link'); return; } void run(() => api.patch(`/ht/consumers/${id}`, c), 'Location saved'); };
  const gps = () => navigator.geolocation?.getCurrentPosition((p) => void run(() => api.patch(`/ht/consumers/${id}`, { lat: +p.coords.latitude.toFixed(6), lng: +p.coords.longitude.toFixed(6) }), 'Location saved from this device'), () => setMsg('Location permission was refused on this device'));
  const propose = () => run(async () => { const p = await api.post<{ id: string }>(`/ht/consumers/${id}/proposals`, kwp ? { kwp: Number(kwp) } : {}); window.location.href = `/unite-solar/ht/proposals/${p.id}`; });
  const roofNeed = d.estimate.kwp != null ? d.estimate.kwp * ROOF_M2_PER_KWP : null;
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <div className="cz-row cz-no-print" style={{ justifyContent: 'space-between' }}><Link href="/unite-solar/ht">← All HT consumers</Link><Button size="sm" variant="secondary" onClick={lock}><Icon name="lock" size={14} /> Lock</Button></div>
      <header className="cz-card cz-ht-head">
        <span className="cz-ht-seg" data-seg={d.segment}>{HT_SEGMENT_LABELS[d.segment]}</span>{d.greenOpenAccess && d.segment !== 'open_access' && <span className="cz-finder-tag" data-tone="green">Eligible for green open access (≥ 100 kVA)</span>}
        <h2>{d.name}</h2>
        <p className="cz-muted">{[d.address, d.section, d.division, d.circle].filter(Boolean).join(' · ')}</p>
        <dl className="cz-ht-facts">
          <div><dt>Service no.</dt><dd>{d.scno}</dd></div>
          <div><dt>Category</dt><dd>{cat(d.category)}{d.categoryName ? ` · ${d.categoryName}` : ''}</dd></div>
          <div><dt>Voltage</dt><dd>{d.voltageKv ? `${d.voltageKv} kV` : '—'}</dd></div>
          <div><dt>Contracted demand</dt><dd>{n0(d.cmdKva)} kVA</dd></div>
          <div><dt>Service type</dt><dd>{d.govt ? 'Government' : 'Non-government'}</dd></div>
          <div><dt>Industry</dt><dd>{d.industryType ?? 'Not stated'}</dd></div>
          <div><dt>Status</dt><dd>{HT_LEAD_STATUS_LABELS[d.status as keyof typeof HT_LEAD_STATUS_LABELS]}{d.assignee ? ` · ${d.assignee}` : ''}</dd></div>
        </dl>
        <ul className="cz-ht-reasons">{d.segmentReasons.map((x) => <li key={x}>{x}</li>)}</ul>
      </header>
      {msg && <Alert tone="info">{msg}</Alert>}

      <section className="cz-card" aria-label="Approximate consumption">
        <h3>Approximate consumption and solar size <small className="cz-muted">(estimate)</small></h3>
        <dl className="cz-ht-facts">
          <div><dt>Energy sales in record</dt><dd>{n0(d.energySales)} kWh ({d.salesPeriod})</dd></div>
          <div><dt>About per month</dt><dd>{n0(d.estimate.monthlyKwh)} kWh</dd></div>
          <div><dt>About per year</dt><dd>{n0(d.estimate.annualKwh)} kWh</dd></div>
          <div><dt>Solar share targeted</dt><dd>{Math.round(d.estimate.offsetShare * 100)}%</dd></div>
          <div><dt>Suggested plant</dt><dd>{d.estimate.kwp != null ? `${n0(d.estimate.kwp)} kWp` : '—'}</dd></div>
          <div><dt>Generation a year</dt><dd>{n0(d.estimate.annualGenerationKwh)} kWh at {n0(d.yieldKwhPerKwp)} kWh/kWp</dd></div>
        </dl>
        {d.estimate.notes.map((x) => <p key={x} className="cz-muted" style={{ fontSize: 12, margin: '4px 0' }}>{x}</p>)}
      </section>

      <section className="cz-card" aria-label="Site and satellite view">
        <h3>Site, satellite view and existing solar</h3>
        <div className="cz-ht-compare">
          <div>
            {d.lat != null && d.lng != null ? <SatelliteView lat={d.lat} lng={d.lng} tileUrl={d.satelliteTileUrl} /> : <p className="cz-muted">No location yet. Capture it at the visit or paste the coordinates.</p>}
            {can && (
              <div className="cz-row cz-no-print" style={{ gap: 8, alignItems: 'flex-end', flexWrap: 'wrap', marginTop: 8 }}>
                <TextInput label="Coordinates or Google Maps link" value={coords} onChange={(e) => setCoords(e.target.value)} placeholder="17.4401, 78.3489" />
                <Button size="sm" variant="secondary" onClick={saveCoords} disabled={busy || !coords}>Save</Button>
                <Button size="sm" variant="secondary" onClick={gps} disabled={busy}>Use this device’s location</Button>
              </div>
            )}
          </div>
          <table className="cz-table cz-ht-cmp">
            <caption>Compare</caption>
            <tbody>
              <tr><th>Existing solar</th><td>{HT_EXISTING_SOLAR_LABELS[d.existingSolar as keyof typeof HT_EXISTING_SOLAR_LABELS]}{d.existingSolarKw ? ` · ${n0(d.existingSolarKw)} kW` : ''}</td></tr>
              <tr><th>Usable roof (recorded at visit)</th><td>{d.roofAreaSqm != null ? `${n0(d.roofAreaSqm)} m²` : 'Not measured yet'}</td></tr>
              <tr><th>Roof the suggested plant needs</th><td>{roofNeed != null ? `≈ ${n0(roofNeed)} m² (estimate, ${ROOF_M2_PER_KWP} m²/kWp)` : '—'}</td></tr>
              <tr><th>Rooftop that fits</th><td>{d.roofAreaSqm != null ? `≈ ${n0(d.roofAreaSqm / ROOF_M2_PER_KWP)} kWp` : '—'}</td></tr>
            </tbody>
          </table>
        </div>
      </section>

      <section className="cz-card" aria-label="Contact">
        <h3>Contact</h3>
        <p>Phone: <strong>{contact ? contact.phone ?? '—' : d.hasPhone ? d.phoneMasked : 'Not in record'}</strong> · E-mail: <strong>{contact ? contact.email ?? '—' : d.hasEmail ? d.emailMasked : 'Not in record'}</strong></p>
        {!contact && can && (d.hasPhone || d.hasEmail) && (
          <div className="cz-row cz-no-print" style={{ gap: 8, alignItems: 'flex-end', flexWrap: 'wrap' }}>
            <TextInput label="Why you need it (recorded)" value={reason} onChange={(e) => setReason(e.target.value)} placeholder="e.g. Call to fix the site visit" />
            <Button size="sm" onClick={reveal} disabled={busy || reason.trim().length < 5}>Show contact</Button>
          </div>
        )}
        <small className="cz-muted">Contact only for the solar offer. Respect “do not call” requests and record them as Not interested.</small>
      </section>

      <section className="cz-card" aria-label="Visits">
        <h3>Site visits</h3>
        {!d.visits.length ? <p className="cz-muted">No visits yet.</p> : <ul className="cz-ht-visits">{d.visits.map((v) => <VisitRow key={v.id} v={v} canEdit={can} onDone={r.reload} lock={lock} />)}</ul>}
        {can && (
          <div className="cz-ht-form cz-no-print">
            <TextInput label="Date and time" type="datetime-local" value={when} onChange={(e) => setWhen(e.target.value)} />
            {d.role === 'manager' && <Select label="Agent" value={agent} onChange={(e) => setAgent(e.target.value)} options={[{ value: '', label: 'Me' }, ...(team.data ?? []).map((m) => ({ value: m.id, label: `${m.name} (${m.role})` }))]} />}
            <TextInput label="Notes" value={notes} onChange={(e) => setNotes(e.target.value)} />
            <Button size="sm" onClick={schedule} disabled={busy || !when}>Schedule visit</Button>
          </div>
        )}
      </section>

      <section className="cz-card" aria-label="Proposals">
        <h3>Proposals</h3>
        {!!d.proposals.length && <ul className="cz-ht-visits">{d.proposals.map((p) => <li key={p.id}><Link href={`/unite-solar/ht/proposals/${p.id}`}>{HT_SEGMENT_LABELS[p.segment]} · {n0(p.summary.kwp)} kWp</Link> <small className="cz-muted">{new Date(p.createdAt).toLocaleDateString('en-IN')}{p.summary.year1Saving != null ? ` · saves about ${rupees(p.summary.year1Saving)} in year 1` : ''}</small></li>)}</ul>}
        {can && (
          <div className="cz-row cz-no-print" style={{ gap: 8, alignItems: 'flex-end', flexWrap: 'wrap' }}>
            <TextInput label="Plant size (kWp) — leave empty to use the estimate" inputMode="decimal" value={kwp} onChange={(e) => setKwp(e.target.value.replace(/[^\d.]/g, ''))} />
            <Button size="sm" onClick={propose} disabled={busy}>Create proposal</Button>
          </div>
        )}
        {d.energyCharge == null && <p className="cz-muted" style={{ fontSize: 12 }}>Savings appear once a Unite administrator sets the energy charge for {cat(d.category)} in HT settings.</p>}
      </section>
    </div>
  );
}

function VisitRow({ v, canEdit, onDone, lock }: { v: Detail['visits'][number]; canEdit: boolean; onDone: () => void; lock: () => void }) {
  const [open, setOpen] = useState(false);
  const [o, setO] = useState({ status: 'completed', existingSolar: 'none', existingSolarKw: '', roofAreaSqm: '', interest: 'medium', notes: '' });
  const [err, setErr] = useState<string | null>(null); const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true); setErr(null);
    const pos = await new Promise<GeolocationPosition | null>((res) => (navigator.geolocation ? navigator.geolocation.getCurrentPosition(res, () => res(null), { timeout: 8000 }) : res(null)));
    try {
      await api.patch(`/ht/visits/${v.id}`, { status: o.status, existingSolar: o.existingSolar, existingSolarKw: o.existingSolarKw ? Number(o.existingSolarKw) : undefined, roofAreaSqm: o.roofAreaSqm ? Number(o.roofAreaSqm) : undefined,
        interest: o.interest, notes: o.notes || undefined, ...(pos && o.status === 'completed' ? { lat: +pos.coords.latitude.toFixed(6), lng: +pos.coords.longitude.toFixed(6) } : {}) });
      setOpen(false); onDone();
    } catch (x) { if (isLocked(x)) lock(); else setErr(errText(x)); } finally { setBusy(false); }
  };
  return (
    <li>
      <strong>{new Date(v.scheduledAt).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' })}</strong> · {v.agent} · <em>{v.status.replace('_', ' ')}</em>{v.notes ? ` — ${v.notes}` : ''}
      {v.outcome && <small className="cz-muted"> · interest {String(v.outcome.interest ?? '—')}{v.outcome.notes ? ` · ${String(v.outcome.notes)}` : ''}</small>}
      {canEdit && v.status === 'scheduled' && !open && <Button size="sm" variant="secondary" onClick={() => setOpen(true)}>Record outcome</Button>}
      {open && (
        <div className="cz-ht-form">
          <Select label="Visit" value={o.status} onChange={(e) => setO({ ...o, status: e.target.value })} options={[{ value: 'completed', label: 'Completed' }, { value: 'no_show', label: 'Nobody available' }, { value: 'cancelled', label: 'Cancelled' }]} />
          <Select label="Existing solar" value={o.existingSolar} onChange={(e) => setO({ ...o, existingSolar: e.target.value })} options={HT_EXISTING_SOLAR.filter((k) => k !== 'unknown').map((k) => ({ value: k, label: HT_EXISTING_SOLAR_LABELS[k] }))} />
          <TextInput label="Existing solar (kW)" inputMode="decimal" value={o.existingSolarKw} onChange={(e) => setO({ ...o, existingSolarKw: e.target.value.replace(/[^\d.]/g, '') })} />
          <TextInput label="Usable roof (m²)" inputMode="decimal" value={o.roofAreaSqm} onChange={(e) => setO({ ...o, roofAreaSqm: e.target.value.replace(/[^\d.]/g, '') })} />
          <Select label="Interest" value={o.interest} onChange={(e) => setO({ ...o, interest: e.target.value })} options={['high', 'medium', 'low', 'none'].map((k) => ({ value: k, label: k[0].toUpperCase() + k.slice(1) }))} />
          <TextArea label="Notes" value={o.notes} onChange={(e) => setO({ ...o, notes: e.target.value })} rows={2} />
          <FormError message={err} />
          <small className="cz-muted">On a completed visit, this device’s location is saved as the site location if you allow it.</small>
          <Button size="sm" onClick={save} loading={busy}>Save outcome</Button>
        </div>
      )}
    </li>
  );
}

export function HtVisits({ lock }: { lock: () => void }) {
  const [all, setAll] = useState(false);
  const r = useQuery<{ id: string; consumerId: string; scheduledAt: string; status: string; agent: string; name: string; circle: string; cmdKva: number | null; notes: string | null }[]>('/ht/visits', all ? { all: '1' } : {});
  if (r.error) return <DataError error={r.error} onRetry={r.reload} lock={lock} />;
  return (
    <div className="cz-stack" style={{ gap: 12 }}>
      <div className="cz-row" style={{ justifyContent: 'space-between' }}><Link href="/unite-solar/ht">← All HT consumers</Link><label className="cz-check"><input type="checkbox" checked={all} onChange={(e) => setAll(e.target.checked)} /> Whole team (managers)</label></div>
      {!r.data ? <Skeleton height={240} /> : !r.data.length ? <div className="cz-card"><EmptyState title="No visits in the last 30 days or ahead" /></div> : (
        <ul className="cz-card cz-ht-visits">{r.data.map((v) => (
          <li key={v.id}><strong>{new Date(v.scheduledAt).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' })}</strong> · <Link href={`/unite-solar/ht/${v.consumerId}`}>{v.name}</Link> <small className="cz-muted">{v.circle} · {n0(v.cmdKva)} kVA · {v.agent} · {v.status.replace('_', ' ')}{v.notes ? ` · ${v.notes}` : ''}</small></li>
        ))}</ul>
      )}
    </div>
  );
}

interface Proposal {
  id: string; segment: HtSegment; createdAt: string; preparedBy: string | null;
  inputs: { kwp: number; yieldKwhPerKwp: number; epcPerWp: number; gstPct: number; energyCharge: number | null; tariffEscalationPct: number; leasingDiscount: number; openAccessTariff: number | null; openAccessChargesPerKwh: number; years: number; degradationPct: number };
  summary: { kwp: number; year1GenerationKwh: number; lifetimeGenerationKwh: number; shareOfConsumption: number | null; capex: number | null; customerTariff: number | null; year1Saving: number | null; lifetimeSaving: number | null; simplePaybackYears: number | null; notes: string[] };
  consumer: { name: string; address: string | null; circle: string | null; category: number | null; cmdKva: number | null; industryType: string | null };
}

export function HtProposalView({ id, lock }: { id: string; lock: () => void }) {
  const r = useQuery<Proposal>(`/ht/proposals/${id}`);
  if (r.error) return <DataError error={r.error} onRetry={r.reload} lock={lock} />;
  const p = r.data; if (!p) return <Skeleton height={400} />;
  const s = p.summary, i = p.inputs;
  return (
    <article className="cz-card cz-ht-proposal">
      <div className="cz-row cz-no-print" style={{ justifyContent: 'space-between' }}><Link href="/unite-solar/ht">← HT consumers</Link><Button size="sm" onClick={() => window.print()}>Print / save PDF</Button></div>
      <header><span className="cz-bie-eyebrow">UNITE SOLAR · PROPOSAL</span><h2>{HT_SEGMENT_LABELS[p.segment]} for {p.consumer.name}</h2>
        <p className="cz-muted">{[p.consumer.address, p.consumer.circle].filter(Boolean).join(' · ')} · {cat(p.consumer.category)} · {n0(p.consumer.cmdKva)} kVA{p.consumer.industryType ? ` · ${p.consumer.industryType}` : ''}</p>
        <p className="cz-muted" style={{ fontSize: 12 }}>Prepared {new Date(p.createdAt).toLocaleDateString('en-IN')}{p.preparedBy ? ` by ${p.preparedBy}` : ''}. Indicative figures from the consumption on record — confirmed after the site survey and the latest tariff order.</p>
      </header>
      <dl className="cz-ht-facts cz-ht-big">
        <div><dt>Plant size</dt><dd>{n0(s.kwp)} kWp</dd></div>
        <div><dt>Generation, year 1</dt><dd>{n0(s.year1GenerationKwh)} kWh</dd></div>
        <div><dt>Share of your use</dt><dd>{s.shareOfConsumption != null ? `${Math.round(s.shareOfConsumption * 100)}%` : '—'}</dd></div>
        {s.capex != null && <div><dt>Investment incl. GST</dt><dd>{rupees(s.capex)}</dd></div>}
        {s.customerTariff != null && <div><dt>{p.segment === 'leasing' ? 'You pay per kWh' : 'Landed cost per kWh'}</dt><dd>₹{s.customerTariff.toFixed(2)}</dd></div>}
        <div><dt>Saving, year 1</dt><dd>{rupees(s.year1Saving)}</dd></div>
        <div><dt>Saving over {i.years} years</dt><dd>{rupees(s.lifetimeSaving)}</dd></div>
        {s.simplePaybackYears != null && <div><dt>Simple payback</dt><dd>{s.simplePaybackYears.toFixed(1)} years</dd></div>}
      </dl>
      <ul>{s.notes.map((x) => <li key={x}>{x}</li>)}</ul>
      <h3>Assumptions</h3>
      <p className="cz-muted" style={{ fontSize: 13 }}>
        Yield {n0(i.yieldKwhPerKwp)} kWh/kWp a year (Telangana), {(i.degradationPct * 100).toFixed(1)}% degradation a year, {i.years} years.
        {p.segment === 'rooftop_epc' && ` EPC ₹${i.epcPerWp.toFixed(2)}/Wp plus ${Math.round(i.gstPct * 100)}% GST (Unite Solar rate card).`}
        {i.energyCharge != null && ` Current energy charge ₹${i.energyCharge.toFixed(2)}/kWh rising ${(i.tariffEscalationPct * 100).toFixed(1)}% a year.`}
        {p.segment === 'leasing' && ` Leasing tariff ${Math.round(i.leasingDiscount * 100)}% below the energy charge.`}
        {p.segment === 'open_access' && (i.openAccessTariff != null ? ` Open-access generator tariff ₹${i.openAccessTariff.toFixed(2)}/kWh plus ₹${i.openAccessChargesPerKwh.toFixed(2)}/kWh charges.` : ' Open-access tariff not set.')}
        {' '}Fixed (demand) charges, O&amp;M and financing are not included.
      </p>
    </article>
  );
}
