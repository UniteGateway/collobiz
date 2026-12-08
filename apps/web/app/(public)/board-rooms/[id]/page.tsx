'use client';
import { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useParams, useRouter } from 'next/navigation';
import { Alert, Button, Checkbox, Icon, Skeleton, TextArea, TextInput } from '@collabiz/ui';
import { api } from '@/lib/api';
import { isNotFound, useMutation, useQuery } from '@/lib/hooks';
import { send } from '@/components/Collab';
import { ACCESS_ICON, MY_STATUS, ago, type Message, type RoomDetail } from '@/components/BoardRooms';

const PROPOSAL_LABEL = { open: 'Waiting for an answer', accepted: 'Accepted', declined: 'Declined', withdrawn: 'Withdrawn' } as const;
const time = (s: string) => new Date(s).toLocaleTimeString('en-IN', { hour: 'numeric', minute: '2-digit' });

function Bubble({ m, onAnswer, busy }: { m: Message; onAnswer: (id: string, d: 'accept' | 'decline' | 'withdraw') => void; busy: boolean }) {
  if (m.kind === 'system') return <li className="cz-br-sys" data-msg="system"><span>{m.body}</span> <time>{ago(m.at)}</time></li>;
  return (
    <li className={`cz-br-msg${m.mine ? ' mine' : ''}${m.kind === 'proposal' ? ' proposal' : ''}`} data-msg={m.kind} data-proposal-status={m.proposal?.status}>
      <div className="cz-br-who">{m.mine ? 'You' : m.name}{m.org && <span> · {m.org}</span>}<time dateTime={m.at} title={new Date(m.at).toLocaleString('en-IN')}>{time(m.at)}</time></div>
      {m.kind === 'proposal' && <div className="cz-br-ptag"><Icon name="contracts" size={13} />Proposal · <strong>{PROPOSAL_LABEL[m.proposal!.status]}</strong></div>}
      <p>{m.body}</p>
      {m.proposal && (m.proposal.canAnswer || m.proposal.canWithdraw) && (
        <div className="cz-br-pact">
          {m.proposal.canAnswer && <><Button size="sm" disabled={busy} onClick={() => onAnswer(m.id, 'accept')}>Accept</Button><Button size="sm" variant="secondary" disabled={busy} onClick={() => onAnswer(m.id, 'decline')}>Decline</Button></>}
          {m.proposal.canWithdraw && <Button size="sm" variant="ghost" disabled={busy} onClick={() => onAnswer(m.id, 'withdraw')}>Withdraw</Button>}
        </div>
      )}
    </li>
  );
}

/** One board room. Visitors see what it is for and ask to join; members discuss, negotiate and go live. */
export default function BoardRoom() {
  const { id } = useParams<{ id: string }>(); const router = useRouter();
  const q = useQuery<RoomDetail>(`/board-rooms/${id}`);
  const d = q.data; const member = d?.me.status === 'active'; const owner = member && d?.me.role === 'owner';
  const [msgs, setMsgs] = useState<Message[] | null>(null);
  const [text, setText] = useState(''); const [proposal, setProposal] = useState(false);
  const [note, setNote] = useState(''); const [agree, setAgree] = useState(false);
  const [email, setEmail] = useState(''); const [inviteNote, setInviteNote] = useState('');
  const list = useRef<HTMLOListElement>(null);
  const done = (x: RoomDetail) => { q.setData(x); return x; };

  useEffect(() => { if (d) setMsgs(d.messages); }, [d]);
  // New messages every 8 seconds while the room is open on screen
  useEffect(() => {
    if (!member || d?.status !== 'active') return;
    const t = setInterval(() => { if (!document.hidden) api.get<Message[]>(`/board-rooms/${id}/messages`).then(setMsgs).catch(() => undefined); }, 8000);
    return () => clearInterval(t);
  }, [member, d?.status, id]);
  useEffect(() => { list.current?.scrollTo({ top: list.current.scrollHeight }); }, [msgs?.length]);

  const post = useMutation(async () => { const r = await send<Message[]>(`/board-rooms/${id}/messages`, { body: text, kind: proposal ? 'proposal' : 'message' }); setMsgs(r); setText(''); setProposal(false); return r; });
  const answer = useMutation(async (msgId: string, decision: string) => { const r = await send<Message[]>(`/board-rooms/${id}/proposals/${msgId}/${decision}`); setMsgs(r); return r; });
  const join = useMutation(async () => done(await send<RoomDetail>(`/board-rooms/${id}/join`, { note, acceptConfidentiality: agree })));
  const accept = useMutation(async () => done(await send<RoomDetail>(`/board-rooms/${id}/accept`, { acceptConfidentiality: agree })));
  const decide = useMutation(async (memberId: string, decision: 'approve' | 'decline') => done(await send<RoomDetail>(`/board-rooms/${id}/members/${memberId}/${decision}`)));
  const invite = useMutation(async () => { const r = done(await send<RoomDetail>(`/board-rooms/${id}/invite`, { email, note: inviteNote || undefined })); setEmail(''); setInviteNote(''); return r; });
  const remove = useMutation(async (memberId: string) => done(await api.request<RoomDetail>('DELETE', `/board-rooms/${id}/members/${memberId}`)));
  const live = useMutation(async () => { const r = await send<{ room: string }>(`/board-rooms/${id}/live`); router.push(r.room); return r; });
  const leave = useMutation(async () => { await send(`/board-rooms/${id}/leave`); router.push('/board-rooms/mine'); return true; });
  const close = useMutation(async () => done(await send<RoomDetail>(`/board-rooms/${id}/close`)));
  const err = join.error ?? accept.error ?? decide.error ?? remove.error ?? live.error ?? leave.error ?? close.error;

  if (q.loading && !d) return <div className="cz-dr"><div className="cz-dl-hero"><div className="cz-dr-wrap"><Skeleton height={120} /></div></div><div className="cz-dr-wrap" style={{ marginTop: 24 }}><Skeleton height={360} /></div></div>;
  if (q.error || !d) return (
    <div className="cz-dr"><div className="cz-dr-wrap" style={{ paddingTop: 48 }}>
      <div className="cz-dr-empty">{isNotFound(q.error) ? 'This board room is private, closed to you, or the link is wrong.' : 'The board room could not be loaded.'} <Link href="/board-rooms">See open board rooms</Link></div>
    </div></div>
  );
  const next = encodeURIComponent(`/board-rooms/${d.id}`);
  const closed = d.status === 'closed';

  return (
    <div className="cz-dr" data-board-room={d.code}>
      <section className="cz-dl-hero cz-br-hero">
        <div className="cz-dr-wrap">
          <nav className="cz-dr-crumbs" aria-label="Breadcrumb"><Link href="/">Home</Link><span aria-hidden>/</span><Link href="/board-rooms">Board Rooms</Link><span aria-hidden>/</span><span>{d.code}</span></nav>
          <div className="cz-dr-pills" style={{ marginTop: 12 }}>
            <span className="cz-dr-pill">{d.kindLabel}</span>
            <span className="cz-dr-pill"><Icon name={ACCESS_ICON[d.access] ?? 'users'} size={13} />{d.accessLabel}</span>
            {d.confidential && <span className="cz-dr-pill"><Icon name="lock" size={13} />Confidential</span>}
            {d.live && <span className="cz-br-live"><i />Live now</span>}
            {closed && <span className="cz-dr-pill" style={{ background: '#475467' }}>Closed</span>}
          </div>
          <h1 style={{ color: '#fff' }}>{d.title}</h1>
          <p>{d.purpose}</p>
          <p style={{ fontSize: 14, opacity: 0.85 }}>
            Opened by {d.owner} · {d.members.length} {d.members.length === 1 ? 'member' : 'members'}
            {d.deal && <> · for the deal <Link href={`/deals/${d.deal.id}`} style={{ color: '#fde68a' }}>{d.deal.title}</Link></>}
            {d.contract && <> · after signing agreement {d.contract.code}</>}
          </p>
        </div>
      </section>

      <div className="cz-dr-wrap">
        {err && <div style={{ marginTop: 16 }}><Alert tone="danger">{err}</Alert></div>}
        {d.notice && <div style={{ marginTop: 16 }}><Alert tone="warning">{d.notice}</Alert></div>}

        {!member ? (
          <div className="cz-dr-grid" style={{ marginTop: 20 }}>
            <div className="cz-dr-main">
              <section className="cz-dr-card" aria-labelledby="who-h">
                <header><div><h2 id="who-h"><Icon name="users" size={19} />In the room</h2><p>What is said in the room is seen only by its members.</p></div></header>
                <ul className="cz-br-people">{d.members.map((m, i) => <li key={i}><span className="cz-br-av">{(m.name || '?').slice(0, 1)}</span>{m.name}{m.role === 'owner' && <em>Owner</em>}</li>)}</ul>
              </section>
            </div>
            <aside className="cz-dr-side" aria-label="Join">
              <section className="cz-dr-card cz-dr-connect" data-join>
                <header><div><h2><Icon name="share" size={19} />{d.me.status === 'invited' ? 'You are invited' : 'Join this room'}</h2><p>{d.me.status === 'invited' ? 'The owner invited you. Accept to come in.' : 'The owner decides who comes in.'}</p></div></header>
                {closed ? <p className="cz-dr-note">This room is closed.</p>
                  : !d.me.signedIn ? <Link className="cz-dr-cta" href={`/login?next=${next}`} data-join-signin>Sign in to ask to join</Link>
                  : d.me.status === 'requested' ? <div className="cz-dr-ref" data-join-status="requested"><strong>Request sent</strong>The owner will let you in or not; you will get a notification.</div>
                  : d.me.status === 'invited' ? (
                    <form className="cz-stack" style={{ gap: 10 }} onSubmit={(e) => { e.preventDefault(); accept.run(); }} data-form="accept-invite">
                      {d.me.note && <p className="cz-dr-note" style={{ margin: 0 }}>“{d.me.note}”</p>}
                      {d.confidentiality && <Checkbox label={d.confidentiality} checked={agree} onChange={(e) => setAgree(e.target.checked)} />}
                      <Button type="submit" loading={accept.pending} disabled={!!d.confidentiality && !agree}>Accept and come in</Button>
                    </form>
                  ) : d.me.status === 'removed' ? <p className="cz-dr-note">The owner removed you from this room.</p>
                  : !d.me.canRequest ? <p className="cz-dr-note">{!d.me.hasOrg ? 'Choose or create your business account first.' : 'This room does not take requests.'}</p>
                  : (
                    <form className="cz-stack" style={{ gap: 10 }} onSubmit={(e) => { e.preventDefault(); join.run(); }} noValidate data-form="join-room">
                      {d.me.status && <p className="cz-dr-note" style={{ margin: 0 }}>{MY_STATUS[d.me.status]}. You can ask again.</p>}
                      <TextArea label="Who you are and why you want to join" rows={3} value={note} onChange={(e) => setNote(e.target.value)} error={join.fieldErrors.note} />
                      {d.confidentiality && <Checkbox label={d.confidentiality} checked={agree} onChange={(e) => setAgree(e.target.checked)} />}
                      <Button type="submit" loading={join.pending} disabled={note.trim().length < 10 || (!!d.confidentiality && !agree)}>Ask to join</Button>
                    </form>
                  )}
              </section>
            </aside>
          </div>
        ) : (
          <div className="cz-br-grid">
            <section className="cz-dr-card cz-br-talk" aria-labelledby="talk-h">
              <header><div><h2 id="talk-h"><Icon name="messages" size={19} />Discussion</h2><p>{d.confidential ? 'Confidential. ' : ''}Only members see this. Messages are stored encrypted.</p></div></header>
              <ol className="cz-br-msgs" ref={list} aria-live="polite" data-messages>
                {(msgs ?? []).map((m) => <Bubble key={m.id} m={m} busy={answer.pending} onAnswer={(mid, dec) => answer.run(mid, dec)} />)}
              </ol>
              {answer.error && <Alert tone="danger">{answer.error}</Alert>}
              {closed ? <p className="cz-dr-note">This room is closed. The discussion stays here to read.</p> : (
                <form className="cz-br-compose" onSubmit={(e) => { e.preventDefault(); post.run(); }} noValidate data-form="message">
                  {post.error && <Alert tone="danger">{post.error}</Alert>}
                  <TextArea label={proposal ? 'Your proposal: terms the other side can accept or decline' : 'Message'} rows={proposal ? 3 : 2} value={text} onChange={(e) => setText(e.target.value)}
                    onKeyDown={(e) => { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey) && text.trim()) post.run(); }} />
                  <div className="cz-row" style={{ gap: 10, justifyContent: 'space-between', flexWrap: 'wrap', alignItems: 'center' }}>
                    <Checkbox label="Send as a proposal" checked={proposal} onChange={(e) => setProposal(e.target.checked)} />
                    <Button type="submit" loading={post.pending} disabled={!text.trim()}>{proposal ? 'Make proposal' : 'Send'}</Button>
                  </div>
                </form>
              )}
            </section>

            <aside className="cz-stack" style={{ gap: 16 }}>
              <section className="cz-dr-card cz-br-livecard" data-live-card>
                <header><div><h2><Icon name="mic" size={19} />Live discussion</h2><p>{d.liveRoom ? `On now, until ${time(d.liveRoom.until)}.` : 'Video, voice and screen in U meet, for every member.'}</p></div></header>
                {d.liveRoom ? <Link className="cz-dr-cta" href={d.liveRoom.room} data-join-live>Join the live discussion</Link>
                  : !closed && <Button loading={live.pending} onClick={() => live.run()} data-go-live>Go live now</Button>}
              </section>

              {owner && d.requests.length > 0 && (
                <section className="cz-dr-card" aria-labelledby="req-h" data-requests>
                  <header><div><h2 id="req-h"><Icon name="bell" size={19} />Asking to join · {d.requests.length}</h2></div></header>
                  <ul className="cz-br-reqs">{d.requests.map((r) => (
                    <li key={r.id} data-request={r.org}>
                      <strong>{r.name}</strong> <span className="cz-muted">· {r.org} · {ago(r.at)}</span>
                      {r.note && <p>{r.note}</p>}
                      <div className="cz-row" style={{ gap: 8 }}><Button size="sm" loading={decide.pending} onClick={() => decide.run(r.id, 'approve')}>Let in</Button><Button size="sm" variant="ghost" onClick={() => decide.run(r.id, 'decline')}>Decline</Button></div>
                    </li>
                  ))}</ul>
                </section>
              )}

              <section className="cz-dr-card" aria-labelledby="mem-h" data-members>
                <header><div><h2 id="mem-h"><Icon name="users" size={19} />Members · {d.members.length}</h2>{d.seatsLeft != null && <p>One-on-one: {d.seatsLeft ? `${d.seatsLeft} seat left` : 'both seats taken'}.</p>}</div></header>
                <ul className="cz-br-people">
                  {d.members.map((m) => (
                    <li key={m.id}><span className="cz-br-av">{m.name.slice(0, 1)}</span><span>{m.name}<small>{m.org}{d.confidential && m.confidentialityAccepted ? ' · agreed to confidentiality' : ''}</small></span>
                      {m.role === 'owner' ? <em>Owner</em> : owner && !closed && <button type="button" className="cz-link" onClick={() => remove.run(m.id!)} aria-label={`Remove ${m.name}`}>Remove</button>}</li>
                  ))}
                  {d.invited.map((m) => <li key={m.id} className="cz-muted"><span className="cz-br-av">{m.name.slice(0, 1)}</span><span>{m.name}<small>{m.org} · invited</small></span>{owner && <button type="button" className="cz-link" onClick={() => remove.run(m.id)}>Cancel</button>}</li>)}
                </ul>
                {owner && !closed && d.seatsLeft !== 0 && (
                  <form className="cz-stack" style={{ gap: 8, marginTop: 12 }} onSubmit={(e) => { e.preventDefault(); invite.run(); }} noValidate data-form="invite">
                    {invite.error && <Alert tone="danger">{invite.error}</Alert>}
                    <TextInput label="Invite by e-mail" type="email" value={email} onChange={(e) => setEmail(e.target.value)} error={invite.fieldErrors.email} hint="They must have a COLLABIZ business account." />
                    <TextInput label="Note (optional)" value={inviteNote} onChange={(e) => setInviteNote(e.target.value)} />
                    <Button type="submit" size="sm" variant="secondary" loading={invite.pending} disabled={!email.includes('@')}>Send invitation</Button>
                  </form>
                )}
              </section>

              {d.confidentiality && <p className="cz-dr-note" style={{ margin: 0 }}><Icon name="lock" size={13} /> Everyone here agreed: “{d.confidentiality}”</p>}
              {!closed && (owner
                ? <Button variant="ghost" onClick={() => { if (window.confirm('Close this room? Members can still read the discussion, but nobody can write or go live.')) close.run(); }} data-close-room>Close the room</Button>
                : <Button variant="ghost" onClick={() => { if (window.confirm('Leave this room?')) leave.run(); }}>Leave the room</Button>)}
            </aside>
          </div>
        )}
        <div style={{ height: 40 }} />
      </div>
    </div>
  );
}
