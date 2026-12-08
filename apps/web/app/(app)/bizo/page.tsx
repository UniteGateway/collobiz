'use client';
import Link from 'next/link';
import { useState } from 'react';
import { appBrand, sectorName } from '@collabiz/types';
import { Alert, Button, Icon, LoadingState } from '@collabiz/ui';
import { AppDash, DashActions, DashHero, DashStats } from '@/components/AppDashboard';
import { FEATURE_ICON } from '@/components/AppSite';
import { photo } from '@/lib/photos';
import { ApiErrorView, Screen } from '@/components/Screen';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';

interface Status { customers: number; restricted: number; lastExportAt: string | null; canExport: boolean; columns: string[] }

/** BIZO inside COLLABIZ — open the BIZO app, see BIZO for your industry, and move leads both ways by file. */
export default function BizoPage() {
  const b = appBrand('bizo')!;
  const s = useQuery<Status>('/bizo/status');
  const j = useQuery<{ industry: string | null }>('/join/profile');
  const [err, setErr] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const industry = j.data?.industry ?? null;
  const industryUrl = industry ? b.industryPages?.[industry] : undefined;
  async function download() {
    setBusy(true); setErr(null);
    try {
      const text = await api.get<string>('/bizo/export.csv');
      const url = URL.createObjectURL(new Blob([text], { type: 'text/csv;charset=utf-8' }));
      const a = document.createElement('a'); a.href = url; a.download = `collabiz-customers-for-bizo-${new Date().toISOString().slice(0, 10)}.csv`; a.click(); URL.revokeObjectURL(url);
      s.reload();
    } catch (e) { setErr(e instanceof Error ? e.message : 'Could not export'); } finally { setBusy(false); }
  }
  const consented = s.data ? s.data.customers - s.data.restricted : null;
  return (
    <Screen page={{ key: 'bizo', title: 'BIZO', access: 'partner' }} header={false}>
      <AppDash accent={b.accent} app="bizo">
        <DashHero logos={[{ src: b.logo!, alt: 'BIZO logo' }]} eyebrow="Unite business intelligence" title="BIZO"
          text="BIZO finds buyers, markets and opportunities for your business. Use it alongside COLLABIZ and move leads between the two."
          image={photo('finance-charts')}
          actions={<>
            <a className="cz-btn adash-btn-main" href={b.app!.login} target="_blank" rel="noopener noreferrer">Log in to BIZO <Icon name="external" size={14} /></a>
            <a className="cz-btn adash-btn-alt" href={b.app!.signup} target="_blank" rel="noopener noreferrer">Start free on BIZO <Icon name="external" size={14} /></a>
          </>} />

        {s.error ? <ApiErrorView error={s.error} onRetry={s.reload} /> : (
          <DashStats label="Your BIZO link-up" items={[
            { label: 'Customers ready for BIZO', icon: 'users', tone: 'brand', value: s.data ? s.data.customers.toLocaleString('en-IN') : '…', hint: 'In your COLLABIZ CRM' },
            { label: 'With outreach consent', icon: 'verify', tone: 'good', value: consented === null ? '…' : consented.toLocaleString('en-IN'), hint: s.data?.restricted ? `${s.data.restricted} sent without contact details` : 'Contact details included' },
            { label: 'Last sent to BIZO', icon: 'clock', value: s.data ? (s.data.lastExportAt ? new Date(s.data.lastExportAt).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' }) : 'Not yet') : '…', hint: s.data?.lastExportAt ? 'Customer file downloaded' : 'Download below' },
            { label: 'Your industry', icon: 'sector', tone: industry ? 'plain' : 'warn', value: industry ? sectorName(industry) : 'Not set', hint: industry ? 'Used for your BIZO industry page' : <Link href="/board">Set it in the Industry Club</Link> },
          ]} />
        )}

        <DashActions title="Quick actions" items={[
          { id: 'open', title: 'Open BIZO', text: 'Sign in to your BIZO workspace, or create one free.', icon: 'rocket', href: b.app!.login, external: true },
          { id: 'industry', title: 'BIZO for your industry', text: industryUrl ? `See what BIZO does for ${sectorName(industry!)}.` : 'Tell the Industry Club your industry to get a direct link.', icon: 'sector', href: industryUrl ?? '/board', external: !!industryUrl },
          { title: 'Import a BIZO file', text: 'Bring BIZO leads into COLLABIZ as customers, with consent recorded.', icon: 'download', href: '/settings/import' },
          { id: 'partners', title: 'Offer BIZO to your clients', text: 'Promote BIZO with your personal COLLABIZ partner link.', icon: 'share', href: '/ventures/bizo' },
          { title: 'BIZO partner programme', text: 'Join BIZO’s own partner programme on bizo.one.', icon: 'teams', href: 'https://bizo.one/partners', external: true },
          { title: 'Visit bizo.one', text: 'Plans, solutions and help from the BIZO team.', icon: 'globe', href: b.website!, external: true },
        ]} />

        <section className="adash-block adash-flow" aria-labelledby="flow-h">
          <h2 id="flow-h">Move leads between BIZO and COLLABIZ</h2>
          <div className="adash-flow-map" aria-hidden>
            <span className="adash-node"><img src={b.logo} alt="" /></span>
            <span className="adash-arrows"><i>Leads and buyers →</i><i>← Your customers</i></span>
            <span className="adash-node adash-node-cz"><img src="/brand/collabiz-mark.svg" alt="" /><b>COLLABIZ</b></span>
          </div>
          <ol className="adash-steps">
            <li><span>1</span><strong>BIZO → COLLABIZ</strong><p>In BIZO, export your leads or buyers as CSV. In COLLABIZ, import the file as customers: you check the column mapping, duplicates are skipped, and you record the consent basis for each contact.</p><Link className="cz-btn cz-btn-secondary cz-btn-sm" href="/settings/import">Import a BIZO file</Link></li>
            <li><span>2</span><strong>COLLABIZ → BIZO</strong><p>Download your COLLABIZ customers in a BIZO-ready file ({s.data?.columns.join(', ') ?? '…'}) and import it in BIZO’s CRM.</p>
              {s.error ? null : !s.data ? <LoadingState /> : s.data.canExport
                ? <Button size="sm" onClick={download} disabled={busy}>{busy ? 'Preparing…' : `Download ${s.data.customers} customers`}</Button>
                : <p className="cz-muted">Your business owner or an admin downloads this file.</p>}
            </li>
          </ol>
          {s.data && s.data.restricted > 0 && <Alert tone="info">{s.data.restricted} of your customers have no outreach consent recorded. They are included without personal contact details, because BIZO is used for outreach.</Alert>}
          {s.data?.lastExportAt && <p className="cz-muted" style={{ fontSize: 13.5 }}>Last download {new Date(s.data.lastExportAt).toLocaleString('en-IN')}.</p>}
          {err && <Alert tone="danger">{err}</Alert>}
          <p className="cz-muted" style={{ fontSize: 13.5, marginBottom: 0 }}>Automatic sync and single sign-on will follow when BIZO’s public API launches — BIZO lists it as planned. Until then nothing moves between the two without you.</p>
        </section>

        <section className="adash-block" aria-labelledby="what-h">
          <h2 id="what-h">What BIZO does</h2>
          <ul className="adash-feats">{b.features.map((f) => (
            <li key={f.title}><span className="adash-act-icon"><Icon name={FEATURE_ICON[f.icon] ?? 'check'} size={18} /></span><strong>{f.title}</strong><p>{f.text}</p>
              {f.href && <a href={f.href} target="_blank" rel="noopener noreferrer">Learn more <Icon name="external" size={12} /></a>}</li>
          ))}</ul>
        </section>
      </AppDash>
    </Screen>
  );
}
