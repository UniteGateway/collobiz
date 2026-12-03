'use client';
import { useState } from 'react';
import { Alert, Button, Card, LoadingState } from '@collabiz/ui';
import { BannerHeader } from '@/components/Banner';
import { ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';

interface Row { type: string; name: string; summary: string; engineDefaults: Record<string, unknown>; override: { inputs: Record<string, unknown>; note: string | null; updatedAt: string } | null }

/** POWERROI default financial assumptions: what members start from in each calculator (they can change every value). */
export default function PowerroiAssumptions() {
  const q = useQuery<Row[]>('/admin/powerroi/assumptions');
  const [open, setOpen] = useState<string | null>(null);
  const [text, setText] = useState('');
  const [note, setNote] = useState('');
  const save = useMutation(async (type: string) => { let inputs: unknown; try { inputs = JSON.parse(text || '{}'); } catch { throw new Error('Not valid JSON'); } const r = await api.request('PUT', `/admin/powerroi/assumptions/${type}`, { inputs, note: note || undefined }); q.reload(); return r; });
  return (
    <div className="cz-stack" style={{ gap: 16 }}>
      <BannerHeader title="POWERROI · default assumptions" description="Members start from these values in each calculator and can change every one. Enter only the fields you want to override (JSON); the rest come from the engine defaults. Every change is recorded in the audit log and checked by running the model." />
      {save.error && <Alert tone="danger">{save.error}</Alert>}
      {q.error ? <ApiErrorView error={q.error} onRetry={q.reload} /> : !q.data ? <LoadingState /> : q.data.map((r) => (
        <Card key={r.type} title={r.name} subtitle={r.override ? `Overridden ${new Date(r.override.updatedAt).toLocaleDateString('en-IN')}${r.override.note ? ` — ${r.override.note}` : ''}` : 'Using engine defaults'}
          actions={<Button size="sm" variant="secondary" onClick={() => { setOpen(open === r.type ? null : r.type); setText(JSON.stringify(r.override?.inputs ?? {}, null, 2)); setNote(r.override?.note ?? ''); }}>{open === r.type ? 'Close' : 'Edit defaults'}</Button>}>
          {open === r.type && (
            <div className="cz-stack" style={{ gap: 8 }} data-assumptions={r.type}>
              <details><summary>Engine defaults (for reference)</summary><pre style={{ fontSize: 12, maxHeight: 260, overflow: 'auto' }}>{JSON.stringify(r.engineDefaults, null, 2)}</pre></details>
              <label className="cz-field"><span className="cz-label">Overrides (JSON)</span><textarea className="cz-input" rows={8} value={text} onChange={(e) => setText(e.target.value)} style={{ fontFamily: 'monospace', fontSize: 12.5 }} /></label>
              <label className="cz-field"><span className="cz-label">Note (why, source)</span><input className="cz-input" value={note} onChange={(e) => setNote(e.target.value)} /></label>
              <Button onClick={() => void save.run(r.type)} loading={save.pending}>Save defaults</Button>
            </div>
          )}
        </Card>
      ))}
    </div>
  );
}
