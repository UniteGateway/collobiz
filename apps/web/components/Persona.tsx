'use client';
import { useEffect, useState } from 'react';
import { Alert, Button } from '@collabiz/ui';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';

export interface PersonaState { persona: string | null; personas: { key: string; label: string; hint: string }[] }
const EVENT = 'cz-persona';

/** The member's answer to "What best describes you?" — shared by the menu, home and All features (refreshed on change). */
export function usePersona(enabled = true) {
  const q = useQuery<PersonaState>(enabled ? '/me/persona' : null);
  const { reload } = q;
  useEffect(() => {
    const on = () => reload();
    window.addEventListener(EVENT, on);
    return () => window.removeEventListener(EVENT, on);
  }, [reload]);
  return q;
}

/** Chips for choosing a role. Saving re-orders the menu at once; it never hides or locks a module. */
export function PersonaPicker({ compact = false, onDone }: { compact?: boolean; onDone?: () => void }) {
  const q = usePersona();
  const [busy, setBusy] = useState<string | null>(null);
  const [err, setErr] = useState<string | null>(null);
  const pick = async (persona: string | null) => {
    setBusy(persona ?? 'none'); setErr(null);
    try { await api.put('/me/persona', { persona }); window.dispatchEvent(new Event(EVENT)); onDone?.(); }
    catch { setErr('Could not save your choice. Please try again.'); }
    finally { setBusy(null); }
  };
  const d = q.data;
  if (!d) return null;
  return (
    <div className="cz-persona" data-testid="persona-picker">
      {!compact && <p className="cz-muted" style={{ margin: '0 0 10px' }}>We put the tools you need first. Everything else stays one click away under its group and on this page.</p>}
      <div className="cz-persona-grid" role="radiogroup" aria-label="What best describes you?">
        {d.personas.map((p) => (
          <button key={p.key} type="button" role="radio" aria-checked={d.persona === p.key} className={`cz-persona-opt${d.persona === p.key ? ' is-on' : ''}`} disabled={!!busy} onClick={() => pick(p.key)}>
            <strong>{p.label}</strong><span>{p.hint}</span>
          </button>
        ))}
      </div>
      {d.persona && !compact && <Button variant="ghost" size="sm" onClick={() => pick(null)} disabled={!!busy}>Clear my choice</Button>}
      {err && <Alert tone="danger">{err}</Alert>}
    </div>
  );
}

/** Home card shown until the member answers (or dismisses for this browser). */
export function PersonaPrompt() {
  const q = usePersona();
  const [hidden, setHidden] = useState(true);
  useEffect(() => { try { setHidden(localStorage.getItem('cz-persona-later') === '1'); } catch { setHidden(false); } }, []);
  if (!q.data || q.data.persona || hidden) return null;
  return (
    <section className="cz-card cz-persona-card" aria-labelledby="persona-h">
      <div className="cz-card-head"><div><h2 id="persona-h">What best describes you?</h2><p>Pick one and we will put your most useful tools first. You can change it any time on All features.</p></div>
        <Button variant="ghost" size="sm" onClick={() => { try { localStorage.setItem('cz-persona-later', '1'); } catch { /* private mode */ } setHidden(true); }}>Later</Button></div>
      <PersonaPicker compact />
    </section>
  );
}
