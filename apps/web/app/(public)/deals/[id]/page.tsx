'use client';
import { useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { Alert, Button, Icon, Skeleton, TextArea, TextInput, type IconName } from '@collabiz/ui';
import { api } from '@/lib/api';
import { isNotFound, useMutation, useQuery } from '@/lib/hooks';
import { send } from '@/components/Collab';
import { RoomCard, type RoomSummary } from '@/components/BoardRooms';
import { RISK_DOT, RiskGauge, RoiChart, VideoEmbed, fileSize, rupees, type Dashboard } from '@/components/DealRoom';

const DOC_ICON: Record<string, IconName> = { presentation: 'documents', pitch_deck: 'rocket', agreement: 'contracts', brochure: 'bookmark', financials: 'earnings', licence: 'award', other: 'documents' };
const SEC_ICON: Record<string, IconName> = { refundable_deposit: 'coins', bank_guarantee: 'verify', escrow: 'lock', buy_back: 'barter', collateral: 'building', insurance: 'check', exclusive_territory: 'map', exit_clause: 'logout', other: 'check' };
const day = (s: string) => new Date(s).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' });
const when = (s: string) => new Date(s).toLocaleString('en-IN', { weekday: 'short', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });

function Section({ id, icon, title, sub, badge, children }: { id: string; icon: IconName; title: string; sub?: React.ReactNode; badge?: React.ReactNode; children: React.ReactNode }) {
  return (
    <section id={id} className="cz-dr-card" aria-labelledby={`${id}-h`} data-dr-section={id}>
      <header><div><h2 id={`${id}-h`}><Icon name={icon} size={19} />{title}</h2>{sub && <p>{sub}</p>}</div>{badge}</header>
      {children}
    </section>
  );
}

/** One business deal as a dashboard: everything a business needs to decide, then Connect. */
export default function DealDashboard() {
  const { id } = useParams<{ id: string }>();
  const q = useQuery<Dashboard>(`/public/deals/${id}`);
  const rooms = useQuery<RoomSummary[]>('/public/board-rooms', { deal: id });
  const [bring, setBring] = useState(''); const [msg, setMsg] = useState('');
  const [topic, setTopic] = useState(''); const [slots, setSlots] = useState(['', '', '']);
  const [docTab, setDocTab] = useState('all');
  const connect = useMutation(async () => { const x = await send<{ reference: string; note: string }>(`/business-offers/${id}/interest`, { bring, message: msg || undefined }); q.reload(); return x; });
  const expert = useMutation(async () => {
    const preferred = slots.filter(Boolean).map((s) => new Date(s).toISOString());
    const x = await send<{ reference: string; note: string }>(`/deals/${id}/expert`, { topic, preferred }); q.reload(); return x;
  });
  const open = useMutation(async (fileId: string) => { const r = await api.get<{ url: string }>(`/public/deals/${id}/files/${fileId}/url`); window.open('/api' + r.url, '_blank', 'noopener'); return true; });

  if (q.loading && !q.data) return <div className="cz-dr"><div className="cz-dl-hero"><div className="cz-dr-wrap"><Skeleton height={140} /></div></div><div className="cz-dr-wrap" style={{ marginTop: 24 }}><Skeleton height={400} /></div></div>;
  if (q.error || !q.data) return (
    <div className="cz-dr"><div className="cz-dr-wrap" style={{ paddingTop: 48 }}>
      <div className="cz-dr-empty">{isNotFound(q.error) ? 'This deal is not open any more, or the link is wrong.' : 'The deal could not be loaded.'} <Link href="/deals">See all business deals</Link></div>
    </div></div>
  );
  const d = q.data; const v = d.viewer; const next = encodeURIComponent(`/deals/${d.id}`);
  const place = [d.city, d.region].filter(Boolean).join(', ') || 'Location on request';
  const docs = d.documents.filter((x) => docTab === 'all' || x.kind === docTab);
  const kinds = [...new Map(d.documents.map((x) => [x.kind, x.kindLabel])).entries()];
  const tabs: [string, string][] = [['overview', 'Overview'], ['return', 'Return'], ['risk', 'Risk'], ['protections', 'Protections'], ['market', 'Market study'], ['documents', 'Documents'], ['media', 'Pictures & videos'], ['expert', 'Expert advice'], ['board-room', 'Board room']];

  return (
    <div className="cz-dr" data-deal-dashboard={d.id}>
      <section className="cz-dr-hero">
        <div className="cz-dr-wrap">
          <div className="cz-dr-hero-top"><nav className="cz-dr-crumbs" aria-label="Breadcrumb"><Link href="/">Home</Link><span aria-hidden>/</span><Link href="/deals">Business deals</Link><span aria-hidden>/</span><Link href={`/deals?category=${d.category}`}>{d.categoryLabel}</Link></nav>{v.canEdit && <Link className="cz-dr-edit" href={`/deals/${d.id}/edit`} data-edit-dashboard><Icon name="edit" size={15} />Edit dashboard</Link>}</div>
          <div className="cz-dr-pills">
            <span className="cz-dr-pill">{d.categoryLabel}</span>
            <span className="cz-dr-pill">{d.side === 'seeking' ? 'Seeking partners' : 'Offering'}</span>
            {d.owner.verified && <span className="cz-dr-pill ok"><Icon name="verify" size={13} />{d.owner.unite ? 'Unite Group company' : 'Verified business'}</span>}
            <span className="cz-dr-pill">{d.sourceLabel}</span>
            {!d.live && <span className="cz-dr-pill" style={{ background: '#B54708' }}>Not live · only you and the Unite team see this</span>}
          </div>
          <h1>{d.title}</h1>
          <p>{d.owner.name} · {place} · {d.sectorName} · {d.code}</p>
          <div className="cz-dr-kpis" data-dr-kpis>
            <div className="cz-dr-kpi"><span>Investment</span><strong>{d.roi ? rupees(d.roi.investment) : 'On request'}</strong><small>{d.roi ? 'Owner’s figure' : 'Ask the owner'}</small></div>
            <div className="cz-dr-kpi"><span>Monthly net</span><strong>{d.roi ? rupees(d.roi.monthlyNet) : '—'}</strong><small>{d.roi ? 'Revenue less costs' : 'No projection yet'}</small></div>
            <div className="cz-dr-kpi"><span>Payback</span><strong>{d.roi ? (d.roi.paybackMonth ? `${d.roi.paybackMonth} months` : `Over ${d.roi.horizonMonths} months`) : '—'}</strong><small>{d.roi?.checked ? 'Checked by the Unite team' : d.roi ? 'Not checked yet' : ''}</small></div>
            <div className="cz-dr-kpi"><span>Risk meter</span><strong><i style={{ width: 10, height: 10, borderRadius: '50%', background: RISK_DOT[d.risk.band], display: 'inline-block', marginRight: 8, verticalAlign: 'middle' }} />{d.risk.bandLabel}</strong><small>{d.risk.score} / 100 · from the facts below</small></div>
          </div>
        </div>
      </section>

      <div className="cz-dr-tabs"><div className="cz-dr-wrap"><nav aria-label="Deal sections">{tabs.map(([h, l]) => <a key={h} href={`#${h}`}>{l}</a>)}</nav></div></div>

      <div className="cz-dr-wrap">
        <div className="cz-dr-grid">
          <div className="cz-dr-main">
            {d.notice && <Alert tone="warning">{d.notice}</Alert>}

            <Section id="overview" icon="briefcase" title="The deal" badge={<span className="cz-dr-badge">Open until {day(d.expiresOn)}</span>}>
              <p style={{ margin: 0, lineHeight: 1.6, whiteSpace: 'pre-line' }}>{d.summary}</p>
              <dl className="cz-dr-facts">
                <div><dt>Deal type</dt><dd>{d.categoryLabel}</dd></div>
                <div><dt>Owner</dt><dd>{d.owner.name}</dd></div>
                <div><dt>Place</dt><dd>{place}</dd></div>
                {d.territory && <div><dt>Territory</dt><dd>{d.territory}</dd></div>}
                <div><dt>Money up front</dt><dd>{d.upfrontRequired ? (d.upfrontAmount ? rupees(d.upfrontAmount / 100) : 'Yes') : 'Not asked'}</dd></div>
                {d.publishedAt && <div><dt>Listed</dt><dd>{day(d.publishedAt)}</dd></div>}
              </dl>
              {d.eligibility && <p className="cz-dr-note" style={{ marginTop: 12 }}><strong>Who can apply:</strong> {d.eligibility}</p>}
              {d.sourceUrl && <p className="cz-dr-note" style={{ marginTop: 8 }}>Found on a public page: <a href={d.sourceUrl} target="_blank" rel="noopener noreferrer" data-deal-source>{d.sourceUrl}</a></p>}
            </Section>

            <Section id="return" icon="trend" title="Return on investment" sub="The owner’s own figures, drawn month by month. COLLABIZ does not forecast returns."
              badge={d.roi ? <span className={`cz-dr-badge${d.roi.checked ? ' ok' : ''}`}>{d.roi.checked ? `Checked by ${d.roi.checked.by}` : 'Owner’s figures · not checked'}</span> : undefined}>
              {d.roi ? (<>
                <div className="cz-dr-stats">
                  <div><span>Investment</span><strong>{rupees(d.roi.investment)}</strong></div>
                  <div><span>Monthly revenue</span><strong>{rupees(d.roi.monthlyRevenue)}</strong></div>
                  <div><span>Monthly costs</span><strong>{rupees(d.roi.monthlyCost)}</strong></div>
                  <div><span>Return over {d.roi.horizonMonths} months</span><strong>{d.roi.roiPercent > 0 ? '+' : ''}{d.roi.roiPercent}%</strong></div>
                </div>
                <RoiChart points={d.roi.points} paybackMonth={d.roi.paybackMonth} />
                <p className="cz-dr-note">Money still to recover is below the line; above it you are ahead. {d.roi.startMonth ? `No earnings for the first ${d.roi.startMonth} month${d.roi.startMonth > 1 ? 's' : ''} (setting up). ` : ''}Basis: {d.roi.basis}</p>
              </>) : <div className="cz-dr-empty">{d.regulated ? 'Return projections are not shown for sales, acquisitions or investments.' : 'The owner has not given return figures yet. Ask in your interest or book an expert session.'}</div>}
            </Section>

            <Section id="risk" icon="alert" title="Risk meter" sub={d.risk.note}>
              <div className="cz-dr-risk">
                <RiskGauge risk={d.risk} />
                <ul className="cz-dr-factors" aria-label="What moved the risk meter">
                  {d.risk.factors.map((f) => (
                    <li key={f.label}><span>{f.label}</span><b><i style={{ background: f.effect > 0 ? RISK_DOT.higher : RISK_DOT.lower }} />{f.effect > 0 ? `+${f.effect}` : `−${-f.effect}`}</b></li>
                  ))}
                </ul>
              </div>
            </Section>

            <Section id="protections" icon="lock" title="Securities and protections" sub="What protects your money, as the owner offers it. Read the agreement for the exact terms.">
              {d.securities.length ? (
                <ul className="cz-dr-list">{d.securities.map((s, i) => (
                  <li key={i} className="cz-dr-sec"><i><Icon name={SEC_ICON[s.kind] ?? 'check'} size={18} /></i><div><strong>{s.label}</strong><small>{s.detail}</small></div>{s.value ? <em>{s.value}</em> : <span />}</li>
                ))}</ul>
              ) : <div className="cz-dr-empty">No protection is offered for money you put in. Ask the owner about a deposit, guarantee or buy-back before you commit.</div>}
            </Section>

            <Section id="market" icon="globe" title="Market study" sub="From the owner or the Unite team, with the sources they used.">
              {d.market && (d.market.size || d.market.demand || d.market.competition || d.market.location) ? (<>
                <div className="cz-dr-market">
                  {d.market.size && <div><h3>Market size</h3><p>{d.market.size}</p></div>}
                  {d.market.demand && <div><h3>Demand</h3><p>{d.market.demand}</p></div>}
                  {d.market.competition && <div><h3>Competition</h3><p>{d.market.competition}</p></div>}
                  {d.market.location && <div><h3>Location</h3><p>{d.market.location}</p></div>}
                </div>
                {d.market.sources.length ? <ul className="cz-dr-sources" aria-label="Sources">{d.market.sources.map((s) => <li key={s.label}>{s.url ? <a href={s.url} target="_blank" rel="noopener noreferrer">{s.label}</a> : s.label}</li>)}</ul>
                  : <p className="cz-dr-note">No sources given.</p>}
              </>) : <div className="cz-dr-empty">No market study yet.</div>}
            </Section>

            <Section id="documents" icon="documents" title="Documents vault" sub="Presentations, pitch decks, agreements, brochures and more. Each file says who can open it."
              badge={<span className="cz-dr-badge">{d.documents.length} file{d.documents.length === 1 ? '' : 's'}</span>}>
              {d.documents.length ? (<>
                {kinds.length > 1 && <div className="cz-dr-vtabs" role="group" aria-label="Filter documents"><button type="button" aria-pressed={docTab === 'all'} onClick={() => setDocTab('all')}>All</button>{kinds.map(([k, l]) => <button key={k} type="button" aria-pressed={docTab === k} onClick={() => setDocTab(k)}>{l}</button>)}</div>}
                {open.error && <Alert tone="danger">{open.error}</Alert>}
                <ul className="cz-dr-list">{docs.map((x) => (
                  <li key={x.id} className={`cz-dr-doc${x.canOpen ? '' : ' locked'}`} data-doc={x.title}>
                    <i><Icon name={x.canOpen ? DOC_ICON[x.kind] ?? 'documents' : 'lock'} size={18} /></i>
                    <div><strong>{x.title}</strong><small>{x.kindLabel} · {x.mime === 'application/pdf' ? 'PDF' : 'Picture'} · {fileSize(x.size)} · {x.accessLabel}</small></div>
                    {x.canOpen ? <Button size="sm" variant="secondary" onClick={() => open.run(x.id)}><Icon name="download" size={15} />Open</Button>
                      : <span className="need"><Icon name="lock" size={13} />{x.need === 'Sign in to open' ? <Link href={`/login?next=${next}`}>Sign in to open</Link> : x.need}</span>}
                  </li>
                ))}</ul>
              </>) : <div className="cz-dr-empty">No documents shared yet.</div>}
            </Section>

            <Section id="media" icon="eye" title="Pictures and videos">
              {d.media.length || d.videos.length ? (<>
                {!!d.videos.length && <div className="cz-dr-media" style={{ gridTemplateColumns: 'repeat(auto-fill, minmax(min(100%, 300px), 1fr))', marginBottom: d.media.length ? 12 : 0 }}>{d.videos.map((x) => <VideoEmbed key={x.url} {...x} />)}</div>}
                {!!d.media.length && <div className="cz-dr-media">{d.media.map((m) => <figure key={m.id}><img src={`/api${m.url}`} alt={m.title} loading="lazy" /><figcaption>{m.title}</figcaption></figure>)}</div>}
              </>) : <div className="cz-dr-empty">No pictures or videos yet.</div>}
            </Section>

            <Section id="expert" icon="users" title="Expert advice" sub="Talk it through with the Unite team online, in U meet, before you decide.">
              {d.expert.mine && d.expert.mine.status !== 'done' && d.expert.mine.status !== 'cancelled' ? (
                <div className="cz-dr-empty" data-expert-mine style={{ background: '#EAF2FF', borderStyle: 'solid', borderColor: '#C9DCFB' }}>
                  <strong>{d.expert.mine.statusLabel} · {d.expert.mine.reference}</strong><br />
                  {d.expert.mine.startsAt ? <>Your session is on {when(d.expert.mine.startsAt)}. {d.expert.mine.room && <Link href={d.expert.mine.room}>Join in U meet</Link>}</> : 'The Unite team will choose one of your times and send you a U meet link.'}
                </div>
              ) : !d.expert.available ? <div className="cz-dr-empty">Expert sessions are not offered for this deal.</div>
                : v.isOwner ? <div className="cz-dr-empty">Businesses looking at your deal can book a session with the Unite team here.</div>
                : !v.signedIn ? <div className="cz-dr-empty">Sign in to book a free online session with the Unite team. <Link href={`/login?next=${next}`}>Sign in</Link></div>
                : !d.live ? <div className="cz-dr-empty">This deal is not open.</div>
                : (
                <form data-form="expert" className="cz-stack" style={{ gap: 10 }} onSubmit={(e) => { e.preventDefault(); expert.run(); }} noValidate>
                  {expert.error && <Alert tone="danger">{expert.error}</Alert>}
                  {expert.data && <Alert tone="success" title={`Request sent · ${expert.data.reference}`}>{expert.data.note}</Alert>}
                  <TextArea label="What would you like advice on?" rows={2} value={topic} onChange={(e) => setTopic(e.target.value)} error={expert.fieldErrors.topic} placeholder="For example: is the payback realistic for my town?" />
                  <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
                    {slots.map((s, i) => <TextInput key={i} type="datetime-local" label={i === 0 ? 'Time that suits you' : `Another time (optional)`} value={s} onChange={(e) => setSlots(slots.map((x, j) => (j === i ? e.target.value : x)))} error={i === 0 ? expert.fieldErrors.preferred : undefined} />)}
                  </div>
                  <div><Button type="submit" loading={expert.pending} disabled={!topic.trim() || !slots[0]}>Book an expert session</Button></div>
                </form>
              )}
            </Section>
            <Section id="board-room" icon="users" title="Board room" sub="Talk it through live with the owner and other businesses. The owner lets people in."
              badge={v.isOwner || v.canEdit ? <Link className="cz-btn cz-btn-secondary cz-btn-sm" href={`/board-rooms/new?deal=${d.id}`} data-open-deal-room>Open a board room</Link> : undefined}>
              {rooms.data?.length ? <ul className="cz-br-cards">{rooms.data.map((r) => <RoomCard key={r.id} r={r} />)}</ul>
                : <div className="cz-dr-empty" data-deal-rooms-empty>{v.isOwner || v.canEdit ? <>No board room for this deal yet. <Link href={`/board-rooms/new?deal=${d.id}`}>Open one</Link> so interested businesses can ask to join and talk live.</> : <>No open board room for this deal yet. <Link href="/board-rooms">See all board rooms</Link>.</>}</div>}
            </Section>
          </div>

          <aside className="cz-dr-side" aria-label="Connect">
            <section className="cz-dr-card cz-dr-connect" id="connect" data-connect>
              <header><div><h2><Icon name="share" size={19} />Interested? Connect</h2><p>Send an expression of interest. Your contact details are shared only if the owner accepts.</p></div></header>
              {v.isOwner ? (
                <div className="cz-stack" style={{ gap: 8 }}>
                  <p className="cz-dr-note" style={{ marginTop: 0 }}>This is your deal. Interests arrive in your notifications.</p>
                  <Link className="cz-dr-cta ghost" href={`/business-offers/${d.id}`}>Manage interests</Link>
                </div>
              ) : connect.data ? (
                <div className="cz-dr-ref" data-interest-sent><strong>Interest sent · {connect.data.reference}</strong>{connect.data.note}</div>
              ) : v.myInterest ? (
                <div className="cz-dr-ref" data-interest-status={v.myInterest.status}>
                  <strong>{v.myInterest.status === 'accepted' ? 'Accepted' : v.myInterest.status === 'declined' ? 'Not taken forward' : 'Interest sent'} · {v.myInterest.reference}</strong>
                  {v.myInterest.status === 'accepted' ? <>The owner accepted. <Link href={`/business-offers/${d.id}`}>See their contact details</Link>.</> : v.myInterest.status === 'sent' ? 'Waiting for the owner’s answer.' : 'Other deals are open.'}
                </div>
              ) : !v.signedIn ? (
                <div className="cz-stack" style={{ gap: 8 }}>
                  <Link className="cz-dr-cta" href={`/login?next=${next}`} data-connect-signin>Sign in to Connect</Link>
                  <Link className="cz-dr-cta ghost" href={`/start`}>New here? Join free</Link>
                </div>
              ) : !v.canConnect ? (
                <p className="cz-dr-note" style={{ marginTop: 0 }}>{d.regulated ? 'Talk to the Unite team through Expert advice; these deals are not transacted here.' : !v.hasOrg ? 'Choose or create your business account first.' : 'This deal is not open for interest.'}</p>
              ) : (
                <form className="cz-stack" style={{ gap: 10 }} onSubmit={(e) => { e.preventDefault(); connect.run(); }} noValidate data-form="connect">
                  {connect.error && <Alert tone="danger">{connect.error}</Alert>}
                  <TextArea label="What you bring" rows={3} value={bring} onChange={(e) => setBring(e.target.value)} error={connect.fieldErrors.bring} placeholder="Your business, experience, place, capacity" />
                  <TextArea label="Message (optional)" rows={2} value={msg} onChange={(e) => setMsg(e.target.value)} />
                  <Button type="submit" loading={connect.pending} disabled={bring.trim().length < 10}>Send interest</Button>
                </form>
              )}
            </section>
            <section className="cz-dr-card">
              <h2 style={{ fontSize: 16, margin: '0 0 10px' }}>At a glance</h2>
              <ul className="cz-dr-factors">
                <li><span>Documents</span><b>{d.documents.length}</b></li>
                <li><span>Protections</span><b>{d.securities.length}</b></li>
                <li><span>Risk meter</span><b><i style={{ background: RISK_DOT[d.risk.band] }} />{d.risk.score} / 100</b></li>
                <li><span>Expert session</span><b>{d.expert.available ? 'Available' : 'Not offered'}</b></li>
              </ul>
              {d.updatedAt && <p className="cz-dr-note">Dashboard updated {day(d.updatedAt)}.</p>}
              <p className="cz-dr-note"><Link href="/deals">← All business deals</Link></p>
            </section>
          </aside>
        </div>
      </div>
    </div>
  );
}
