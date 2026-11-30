'use client';
import Link from 'next/link';
import { useState } from 'react';
import { Alert, Button, Card, DataTable, Field } from '@collabiz/ui';
import { EB5_CONTACT, EB5_IMPORT_COLUMNS, EB5_IMPORT_MAX_ROWS, EB5_READINESS, EB5_TIMELINES } from '@collabiz/types';
import { Screen } from '@/components/Screen';
import { useEb5 } from '@/components/Eb5';
import { api } from '@/lib/api';
import { useMutation } from '@/lib/hooks';

interface Row { row: number; message?: string; code?: string; id?: string }
interface Result { dryRun: boolean; valid?: number; created?: Row[]; duplicates?: Row[]; errors: Row[] }
const TEMPLATE = `${EB5_IMPORT_COLUMNS.join(',')}\nAsha Rao,India,Hyderabad,asha@example.com,+91 90000 00000,"Spouse, 1 child",Funds identified,6–12 months,WhatsApp,Met at Hyderabad seminar,yes\n`;

/** Bulk-import consented prospects from a CSV file. Check first, then import; duplicates become ownership claims as usual. */
export default function Eb5LeadImport() {
  const { has } = useEb5();
  const [csv, setCsv] = useState(''); const [name, setName] = useState(''); const [fileErr, setFileErr] = useState('');
  const [res, setRes] = useState<Result | null>(null);
  const go = useMutation(async (dryRun: boolean) => { const r = await api.post<Result>('/eb5/leads/import', { csv, dryRun }); setRes(r); return r; });
  const pick = async (f: File | undefined) => { setRes(null); setFileErr(''); setName(''); setCsv(''); if (!f) return; if (f.size > 1_000_000) { setFileErr('Choose a file under 1 MB, or split it into smaller files'); return; } setName(f.name); setCsv(await f.text()); };
  const template = () => { const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([TEMPLATE], { type: 'text/csv' })); a.download = 'go-eb5-leads-template.csv'; a.click(); URL.revokeObjectURL(a.href); };
  return (
    <Screen page={{ key: 'eb5-lead-import', title: 'Import leads from CSV', access: 'authenticated' }} eyebrow="GO EB5 · Leads"
      description="Add many consented prospects at once. Check the file first; nothing is saved until you import." actions={<Button variant="secondary" onClick={template}>Download template</Button>}>
      {!has('super_admin', 'citrus_admin', 'business_manager', 'immigration_consultant') && <Alert tone="warning">Only GO EB5 managers can import leads.</Alert>}
      <div className="cz-grid cz-grid-2">
        <Card title="1. Choose the file">
          <form noValidate className="cz-stack" style={{ gap: 12 }} onSubmit={(e) => { e.preventDefault(); go.run(true); }}>
            <Field label={`CSV file (UTF-8, up to ${EB5_IMPORT_MAX_ROWS} rows)`} error={fileErr} hint="Required columns: fullName, country, consent (yes), and an email or phone. Others are optional.">
              {(p) => <input type="file" accept=".csv,text/csv" onChange={(e) => void pick(e.target.files?.[0])} {...p} />}
            </Field>
            {go.error && <Alert tone="danger">{go.error}</Alert>}
            <div className="cz-row" style={{ gap: 8 }}>
              <Button type="submit" variant="secondary" disabled={!csv} loading={go.pending && !res}>Check file</Button>
              <Button type="button" disabled={!res?.dryRun || !res.valid} loading={go.pending && !!res} onClick={() => go.run(false)}>Import {res?.dryRun && res.valid ? `${res.valid} lead${res.valid === 1 ? '' : 's'}` : ''}</Button>
            </div>
            {name && <p className="cz-muted" style={{ fontSize: 13, margin: 0 }}>Selected: {name}</p>}
          </form>
        </Card>
        <Card title="Allowed values">
          <dl className="cz-dl">
            <dt>readiness</dt><dd>{EB5_READINESS.join(' · ')} (blank = Not sure)</dd>
            <dt>timeline</dt><dd>{EB5_TIMELINES.join(' · ')} (blank = 6–12 months)</dd>
            <dt>contactPreference</dt><dd>{EB5_CONTACT.join(' · ')}</dd>
            <dt>consent</dt><dd>yes — the person agreed to be contacted by GO EB5. Rows without it are rejected.</dd>
          </dl>
        </Card>
      </div>
      {res && (res.dryRun ? (
        <Alert tone={res.errors.length ? 'warning' : 'success'} title={`${res.valid} row${res.valid === 1 ? '' : 's'} ready to import`}>
          {res.errors.length ? `${res.errors.length} row${res.errors.length === 1 ? '' : 's'} will be skipped — see below. Fix the file and check again, or import the valid rows.` : 'All rows passed the checks.'}
        </Alert>
      ) : (
        <Alert tone="success" title={`${res.created?.length ?? 0} lead${res.created?.length === 1 ? '' : 's'} imported`}>
          {res.duplicates?.length ? `${res.duplicates.length} matched existing prospects and went to compliance as ownership claims. ` : ''}<Link href="/eb5/leads">Open the pipeline</Link>
        </Alert>
      ))}
      {res && res.errors.length > 0 && <Card title="Rows skipped"><DataTable rows={res.errors} rowKey={(r) => String(r.row)} caption="Rows skipped" columns={[{ key: 'r', header: 'Row', render: (r) => r.row }, { key: 'm', header: 'Problem', render: (r) => r.message }]} /></Card>}
      {res && !res.dryRun && (res.created?.length ?? 0) > 0 && <Card title="New leads"><DataTable rows={res.created ?? []} rowKey={(r) => String(r.row)} caption="New leads" columns={[{ key: 'r', header: 'Row', render: (r) => r.row }, { key: 'c', header: 'Lead', render: (r) => <Link href={`/eb5/leads/${r.id}`}>{r.code}</Link> }]} /></Card>}
    </Screen>
  );
}
