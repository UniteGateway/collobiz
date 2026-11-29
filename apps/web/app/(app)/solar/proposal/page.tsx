'use client';
import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { INDIA_STATES } from '@collabiz/types';
import { Alert, Button, ButtonLink, Checkbox, Select, TextInput } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { api } from '@/lib/api';

interface Extract { units: number | null; amount: number | null; sanctionedLoadKw: number | null; billingMonths: number; consumerNo: string | null; discom: string | null; segment: string | null; monthlyUnits: number | null; tariff: number | null; found: string[]; readBy?: 'text' | 'ai' }
interface Calc { capacityKw: number; total: number; subsidy: number; net: number; ppa: { tariff: number; termYears: number } | null; savings: { annualGeneration: number; yearOneSavings: number; lifetimeSavings: number; paybackYears: number | null; co2TonnesPerYear: number; years: number } }
interface Option { model: 'kit' | 'epc' | 'ppa'; ok: boolean; calc?: Calc; kit?: { id: string; name: string | null } | null; reason?: string }
const MODEL: Record<string, [string, string]> = { kit: ['Solar kit', 'Ready-made system, fastest to install'], epc: ['Rooftop EPC', 'Designed and installed for this site; you own it'], ppa: ['Solar PPA', 'No upfront cost; pay per unit generated'] };
const CONSENT = [['meeting_minutes', 'In a meeting (noted in minutes)'], ['recorded_call', 'On a recorded call'], ['written_email', 'By e-mail'], ['signed_letter', 'Signed letter or form']];
const rs = (paise: number) => `₹${Math.round(paise / 100).toLocaleString('en-IN')}`;

/** Bill to proposal: photo or PDF of the bill → check the numbers → kit, EPC and PPA side by side → proposal in one go. */
export default function BillToProposal() {
  const router = useRouter();
  const [step, setStep] = useState(1);
  const [bill, setBill] = useState<{ id: string; extract: Extract; message: string; readable: boolean } | null>(null);
  const [site, setSite] = useState({ segment: 'commercial', region: 'IN-TG', units: '', amount: '', load: '', roof: '' });
  const [cmp, setCmp] = useState<{ options: Option[]; suggested: string | null; note: string } | null>(null);
  const [pick, setPick] = useState<Option | null>(null);
  const [c, setC] = useState({ name: '', phone: '', email: '', city: '', pincode: '', consentMethod: 'meeting_minutes', consent: false });
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const units = Number(site.units), amount = Number(site.amount);
  const siteBody = units > 0 && amount > 0 ? { segment: site.segment, region: site.region, monthlyUnits: Math.round(units), tariff: Math.round((amount * 100) / units), ...(site.load ? { sanctionedLoadKw: Number(site.load) } : {}), ...(site.roof ? { roofAreaSqft: Math.round(Number(site.roof)) } : {}) } : null;

  const upload = async (file: File) => {
    setBusy(true); setErr(null);
    try {
      const fd = new FormData(); fd.append('file', file);
      const r = await api.upload<{ id: string; extract: Extract; message: string; readable: boolean }>('/solar/bills', fd);
      setBill(r);
      const x = r.extract;
      setSite((s) => ({ ...s, units: x.monthlyUnits != null ? String(x.monthlyUnits) : s.units, amount: x.amount != null ? String(Math.round(x.amount / 100 / x.billingMonths)) : s.amount,
        load: x.sanctionedLoadKw != null ? String(x.sanctionedLoadKw) : s.load, segment: x.segment ?? s.segment }));
      setStep(2);
    } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  const compare = async () => {
    if (!siteBody) { setErr('Enter the monthly units and the monthly bill amount.'); return; }
    setBusy(true); setErr(null);
    try { const r = await api.post<{ options: Option[]; suggested: string | null; note: string }>('/solar/compare', { site: siteBody }); setCmp(r); setPick(r.options.find((o) => o.model === r.suggested && o.ok) ?? r.options.find((o) => o.ok) ?? null); setStep(3); }
    catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  const create = async () => {
    if (!pick?.calc || !siteBody) return;
    setBusy(true); setErr(null);
    try {
      const q = await api.post<{ id: string }>('/solar/quotes', { customer: { name: c.name, phone: c.phone, email: c.email, city: c.city, pincode: c.pincode }, consentMethod: c.consentMethod, consent: c.consent,
        site: siteBody, model: pick.model, system: 'on_grid', ...(pick.model === 'kit' && pick.kit ? { kitId: pick.kit.id } : { capacityKw: pick.calc.capacityKw }), ...(bill ? { billId: bill.id } : {}) });
      router.push(`/solar/quotes/${q.id}`);
    } catch (e) { setErr((e as Error).message); setBusy(false); }
  };

  return (
    <Screen page={{ key: 'solar-proposal', title: 'Bill to proposal', access: 'verified-partner' }} actions={<ButtonLink href="/unite-solar" variant="secondary">Unite Solar</ButtonLink>}
      description="Photograph or upload the customer’s electricity bill, check the numbers, compare kit, EPC and PPA side by side, and create the proposal.">
      <ol className="cz-bp-steps" aria-label="Steps">{['Bill', 'Check numbers', 'Compare options', 'Customer & proposal'].map((s, i) => <li key={s} data-state={step === i + 1 ? 'current' : step > i + 1 ? 'done' : 'todo'}>{i + 1}. {s}</li>)}</ol>
      {err && <Alert tone="danger">{err}</Alert>}

      {step === 1 && <section className="cz-card cz-stack" aria-label="Bill">
        <h2 style={{ margin: 0, fontSize: 18 }}>Add the electricity bill</h2>
        <label className="cz-bp-drop">
          <input type="file" accept="application/pdf,image/jpeg,image/png,image/webp" capture="environment" onChange={(e) => { const f = e.target.files?.[0]; if (f) void upload(f); }} aria-label="Bill file" />
          <strong>{busy ? 'Reading the bill…' : 'Take a photo or choose the bill (PDF or image)'}</strong>
          <small className="cz-muted">PDF bills are read directly; photos and scans are read by the AI reader when your administrator has switched it on. You check every number next.</small>
        </label>
        <div><Button variant="secondary" onClick={() => setStep(2)}>Type the numbers instead</Button></div>
      </section>}

      {step === 2 && <section className="cz-card cz-stack" aria-label="Check numbers">
        <h2 style={{ margin: 0, fontSize: 18 }}>Check the numbers</h2>
        {bill && <Alert tone={bill.readable ? 'success' : 'info'}>{bill.message}{bill.extract.discom ? ` DISCOM: ${bill.extract.discom}.` : ''}{bill.extract.consumerNo ? ` Consumer no. ${bill.extract.consumerNo}.` : ''}</Alert>}
        <div className="cz-bp-grid">
          <TextInput label="Units per month (kWh)" inputMode="decimal" value={site.units} onChange={(e) => setSite({ ...site, units: e.target.value.replace(/[^\d.]/g, '') })} />
          <TextInput label="Bill amount per month (₹)" inputMode="decimal" value={site.amount} onChange={(e) => setSite({ ...site, amount: e.target.value.replace(/[^\d.]/g, '') })} />
          <Select label="Customer type" value={site.segment} onChange={(e) => setSite({ ...site, segment: e.target.value })} options={[{ value: 'residential', label: 'Home' }, { value: 'commercial', label: 'Shop / office / commercial' }, { value: 'industrial', label: 'Factory / industrial' }]} />
          <Select label="State" value={site.region} onChange={(e) => setSite({ ...site, region: e.target.value })} options={INDIA_STATES.map(([v, l]) => ({ value: v, label: l }))} />
          <TextInput label="Sanctioned load (kW, optional)" inputMode="decimal" value={site.load} onChange={(e) => setSite({ ...site, load: e.target.value.replace(/[^\d.]/g, '') })} />
          <TextInput label="Free roof area (sq ft, optional)" inputMode="numeric" value={site.roof} onChange={(e) => setSite({ ...site, roof: e.target.value.replace(/\D/g, '') })} />
        </div>
        {siteBody && <p className="cz-muted" style={{ margin: 0 }}>Effective tariff ₹{(siteBody.tariff / 100).toFixed(2)} per unit.</p>}
        <div className="cz-row" style={{ gap: 8 }}><Button onClick={() => void compare()} loading={busy}>Compare options</Button><Button variant="ghost" onClick={() => setStep(1)}>Back</Button></div>
      </section>}

      {step === 3 && cmp && <section className="cz-stack" aria-label="Compare options">
        <div className="cz-bp-options">
          {cmp.options.map((o) => (
            <button key={o.model} type="button" className="cz-card cz-bp-option" data-model={o.model} aria-pressed={pick?.model === o.model} disabled={!o.ok} onClick={() => setPick(o)}>
              <div className="cz-finder-result-head"><strong>{MODEL[o.model][0]}</strong>{cmp.suggested === o.model && <span className="cz-finder-tag" data-tone="green">Suggested</span>}</div>
              <small className="cz-muted">{MODEL[o.model][1]}</small>
              {o.ok && o.calc ? <dl>
                <dt>System</dt><dd>{o.calc.capacityKw} kW{o.kit?.name ? ` · ${o.kit.name}` : ''}</dd>
                {o.model === 'ppa' ? <><dt>Customer pays upfront</dt><dd>₹0</dd><dt>Tariff</dt><dd>₹{((o.calc.ppa?.tariff ?? 0) / 100).toFixed(2)}/kWh · {o.calc.ppa?.termYears} yrs</dd></>
                  : <><dt>Price incl. GST</dt><dd>{rs(o.calc.total)}</dd>{o.calc.subsidy > 0 && <><dt>Subsidy</dt><dd>− {rs(o.calc.subsidy)}</dd></>}<dt>Net cost</dt><dd>{rs(o.calc.net)}</dd></>}
                <dt>Savings, year one</dt><dd>{rs(o.calc.savings.yearOneSavings)}</dd>
                <dt>Payback</dt><dd>{o.calc.savings.paybackYears != null ? `${o.calc.savings.paybackYears} years` : o.model === 'ppa' ? 'No investment' : '—'}</dd>
                <dt>Savings over {o.calc.savings.years} yrs</dt><dd>{rs(o.calc.savings.lifetimeSavings)}</dd>
                <dt>CO₂ avoided</dt><dd>{o.calc.savings.co2TonnesPerYear} t / year</dd>
              </dl> : <p className="cz-muted">{o.reason}</p>}
            </button>
          ))}
        </div>
        <p className="cz-muted" style={{ fontSize: 13, margin: 0 }}>{cmp.note}</p>
        <div className="cz-row" style={{ gap: 8 }}><Button disabled={!pick} onClick={() => setStep(4)}>Continue with {pick ? MODEL[pick.model][0] : '…'}</Button><Button variant="ghost" onClick={() => setStep(2)}>Back</Button></div>
      </section>}

      {step === 4 && pick && <section className="cz-card cz-stack" aria-label="Customer and proposal">
        <h2 style={{ margin: 0, fontSize: 18 }}>Customer and proposal — {MODEL[pick.model][0]}, {pick.calc?.capacityKw} kW</h2>
        <div className="cz-bp-grid">
          <TextInput label="Customer name" value={c.name} onChange={(e) => setC({ ...c, name: e.target.value })} />
          <TextInput label="Mobile (10 digits)" inputMode="numeric" value={c.phone} onChange={(e) => setC({ ...c, phone: e.target.value.replace(/\D/g, '').slice(0, 10) })} />
          <TextInput label="E-mail (optional)" type="email" value={c.email} onChange={(e) => setC({ ...c, email: e.target.value })} />
          <TextInput label="City" value={c.city} onChange={(e) => setC({ ...c, city: e.target.value })} />
          <TextInput label="PIN code (optional)" inputMode="numeric" value={c.pincode} onChange={(e) => setC({ ...c, pincode: e.target.value.replace(/\D/g, '').slice(0, 6) })} />
          <Select label="How the customer asked for this proposal" value={c.consentMethod} onChange={(e) => setC({ ...c, consentMethod: e.target.value })} options={CONSENT.map(([value, label]) => ({ value, label }))} />
        </div>
        <Checkbox label="The customer asked for this proposal and agreed that their bill details are used for it." checked={c.consent} onChange={(e) => setC({ ...c, consent: e.target.checked })} />
        <div className="cz-row" style={{ gap: 8 }}><Button onClick={() => void create()} loading={busy} disabled={!c.consent}>Create proposal</Button><Button variant="ghost" onClick={() => setStep(3)}>Back</Button></div>
        <p className="cz-muted" style={{ fontSize: 13, margin: 0 }}>The proposal opens as a draft you can print or save as PDF, check, and then mark as sent to the customer.</p>
      </section>}
    </Screen>
  );
}
