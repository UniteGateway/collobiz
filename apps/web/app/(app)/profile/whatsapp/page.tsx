'use client';
import { useEffect, useRef, useState } from 'react';
import { Alert, Button, ButtonLink, Skeleton } from '@collabiz/ui';
import { Screen, ApiErrorView } from '@/components/Screen';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';

interface Link { linked: boolean; phone: string | null; optedOut: boolean; code: string | null; codeExpires: string | null; businessNumber: string | null; connected: boolean }
interface Msg { direction: 'in' | 'out'; body: string; status: string; at: string }
const fmt = (s: string) => s.split(/(\*[^*\n]+\*|_[^_\n]+_)/g).map((p, i) => p.startsWith('*') && p.endsWith('*') ? <strong key={i}>{p.slice(1, -1)}</strong> : p.startsWith('_') && p.endsWith('_') ? <em key={i}>{p.slice(1, -1)}</em> : p);

/** Collab on WhatsApp: link your number with a one-time code, and try the same conversation here. */
export default function WhatsappCollab() {
  const st = useQuery<Link>('/me/whatsapp/link');
  const log = useQuery<Msg[]>('/me/whatsapp/messages');
  const [code, setCode] = useState<{ code: string; waLink: string | null; businessNumber: string | null } | null>(null);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const end = useRef<HTMLDivElement>(null);
  useEffect(() => { end.current?.scrollIntoView({ block: 'nearest' }); }, [log.data]);
  const newCode = async () => { setErr(null); try { setCode(await api.post('/me/whatsapp/link-code')); } catch (e) { setErr((e as Error).message); } };
  const unlink = async () => { await api.request('DELETE', '/me/whatsapp/link'); st.reload(); };
  const send = async (t: string) => {
    if (!t.trim()) return; setBusy(true); setErr(null);
    try { await api.post('/me/whatsapp/preview', { text: t.trim() }); setText(''); log.reload(); } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  const s = st.data;
  return (
    <Screen page={{ key: 'whatsapp-collab', title: 'Collab on WhatsApp', access: 'partner' }} description="Find collaborations, apply and track applications from WhatsApp — the same rules and results as the web.">
      {st.error ? <ApiErrorView error={st.error} onRetry={st.reload} /> : !s ? <Skeleton height={300} /> : (
        <div className="cz-wa">
          <section className="cz-card cz-stack" aria-label="Link your WhatsApp number">
            <h2 style={{ margin: 0, fontSize: 18 }}>1 · Link your WhatsApp number</h2>
            {s.linked ? <>
              <p style={{ margin: 0 }}>Linked: <strong>{s.phone}</strong>{s.optedOut ? ' — messages stopped (send START on WhatsApp to turn them back on)' : ''}</p>
              <div><Button variant="secondary" onClick={() => void unlink()}>Unlink this number</Button></div>
            </> : <>
              <p style={{ margin: 0 }}>Create a one-time code, then send it from your WhatsApp to the COLLABIZ business number. Sending it proves the number is yours.</p>
              {code ? <div className="cz-wa-code" data-code={code.code}>
                <span>Send this message from WhatsApp:</span><strong>LINK {code.code}</strong>
                {code.businessNumber ? <>to <strong>+{code.businessNumber}</strong>{code.waLink && <ButtonLink href={code.waLink}>Open WhatsApp</ButtonLink>}</> : <small className="cz-muted">The COLLABIZ WhatsApp number is not set up yet — your administrator adds it in the server settings.</small>}
                <small className="cz-muted">The code works for 30 minutes.</small>
              </div> : <div><Button onClick={() => void newCode()}>Create link code</Button></div>}
            </>}
            {!s.connected && <Alert tone="info">WhatsApp sending is not connected on this server yet (it needs an approved WhatsApp Business account). You can try the conversation below meanwhile.</Alert>}
          </section>
          <section className="cz-card cz-wa-chat" aria-label="Try it here">
            <h2 style={{ margin: 0, fontSize: 18 }}>2 · Try it here</h2>
            <p className="cz-muted" style={{ margin: '4px 0 8px', fontSize: 13 }}>The same conversation you get on WhatsApp. Messages here are not sent to WhatsApp.</p>
            <div className="cz-wa-thread" role="log" aria-live="polite">
              {!log.data?.length && <p className="cz-muted">Say “hi” to start.</p>}
              {log.data?.map((m, i) => <div key={i} className="cz-wa-msg" data-dir={m.direction}>{fmt(m.body)}</div>)}
              <div ref={end} />
            </div>
            {err && <Alert tone="danger">{err}</Alert>}
            <form className="cz-wa-send" onSubmit={(e) => { e.preventDefault(); void send(text); }}>
              <input className="cz-input" aria-label="Message" value={text} onChange={(e) => setText(e.target.value)} placeholder="Type a reply, e.g. 1" maxLength={1000} />
              <Button type="submit" loading={busy}>Send</Button>
            </form>
            <div className="cz-row" style={{ gap: 6, flexWrap: 'wrap', marginTop: 8 }}>{['hi', 'MENU', '2', '3'].map((q) => <button key={q} type="button" className="cz-finder-mic" onClick={() => void send(q)}>{q}</button>)}</div>
          </section>
        </div>
      )}
    </Screen>
  );
}
