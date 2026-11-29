'use client';
/**
 * Smart Collab Finder — /collab. Left: what you do, why, what you have, tell us more. Right: results that update as you
 * choose (debounced; stale answers ignored), then "Find my best collaborations" saves the selections and runs the saved,
 * explained match. Every action opens the real module, application or programme page.
 */
import React, { useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import {
  FINDER_BUSINESS_TYPES, FINDER_GOALS, FINDER_RESOURCES, OPS_STATES, RESOURCE_DETAILS, ENERGY_GOALS, contextual, type DetailField,
} from '@collabiz/types';
import { Alert, Button, ButtonLink, Checkbox, Dialog, EmptyState, Icon, Skeleton, TextArea, TextInput, Select, type IconName } from '@collabiz/ui';
import { api } from '@/lib/api';
import { useQuery } from '@/lib/hooks';
import { photo } from '@/lib/photos';
import { TrustBadge, type TrustBadgeData } from '@/components/TrustBadge';
import { NoticeList, type Notice } from '@/components/PublicNotices';

type Details = Record<string, Record<string, string | number>>;
interface Sel { businessTypes: string[]; goals: string[]; resources: string[]; details: Details; note: string; state: string }
const EMPTY: Sel = { businessTypes: [], goals: [], resources: [], details: {}, note: '', state: '' };
interface Reason { code: string; text: string; points: number }
export interface FinderProgram {
  code: string; title: string; company: string; summary: string; kind: 'module' | 'programme'; model: string; category: string; coverage: string; benefits: string[]; eligibility: string; terms: string | null;
  action: string; href: string; applyHref: string | null; photo: string; image: string | null; status: string; statusLabel: string; accepting: boolean; requiresVerified: boolean; documents: string[];
  questions: { key: string; label: string; type: string; options?: string[]; required?: boolean }[]; unite: boolean; watching?: boolean;
  points?: number; fit?: 'strong' | 'good' | 'possible' | 'none'; fitLabel?: string; reasons?: Reason[]; eligible?: boolean; actionable?: boolean; blockers?: string[]; missing?: string[];
  application?: { id: string; code: string; status: string; statusLabel: string } | null; alternative?: { code: string; title: string } | null;
}
interface Offer { id: string; code: string; title: string; summary: string; category: string; sector: string; city: string | null; region: string | null; publisher: string; regulated: boolean; points: number; fit: string; reasons: Reason[]; href: string; trust?: TrustBadgeData | null }
interface Result { programs: FinderProgram[]; offers: Offer[]; notices?: Notice[]; inferred: { labels: string[]; engine: string }; saved: boolean; note: string; run?: { id: string; engine: string; intentVersion: number } }
interface Profile { org: { name: string | null; city: string | null; verified: boolean }; state: string | null; intent: (Omit<Sel, 'note' | 'state'> & { id: string; note: string | null; state: string | null; version: number }) | null; suggested: { businessTypes: string[]; goals: string[]; resources: string[]; source: string[] }; missing: string[] }
interface App { id: string; code: string; status: string; statusLabel: string; program: { code: string; title: string; company: string; photo: string }; updatedAt: string; submittedAt: string | null }

const DRAFT_KEY = 'cz-finder-draft';
const toggle = (a: string[], v: string) => (a.includes(v) ? a.filter((x) => x !== v) : [...a, v]);
const TONE: Record<string, string> = { open: 'green', invite_only: 'violet', coming_soon: 'amber', pilot: 'sky', closed: 'grey' };
const imgFor = (p: Pick<FinderProgram, 'image' | 'photo'>) => (p.image ? `/api${p.image}` : photo(p.photo));

export function CollabFinder() {
  const profile = useQuery<Profile>('/collab/finder/profile');
  const [sel, setSel] = useState<Sel>(EMPTY);
  const [ready, setReady] = useState(false);
  const [intentId, setIntentId] = useState<string | null>(null);
  const [result, setResult] = useState<Result | null>(null);
  const [busy, setBusy] = useState(false);
  const [searching, setSearching] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const [tab, setTab] = useState<'rec' | 'all' | 'apps'>('rec');
  const [applyTo, setApplyTo] = useState<FinderProgram | null>(null);
  const [savedSearch, setSavedSearch] = useState(false);
  const seq = useRef(0);
  const resultsRef = useRef<HTMLDivElement>(null);
  const apps = useQuery<App[]>('/collab/applications');

  // Prefill once: unsent draft in this browser → saved intent → suggestions from the profile.
  useEffect(() => {
    if (ready || !profile.data) return;
    let draft: Sel | null = null;
    try { const d = localStorage.getItem(DRAFT_KEY); draft = d ? { ...EMPTY, ...JSON.parse(d) } : null; } catch { /* storage unavailable */ }
    const p = profile.data;
    if (draft && (draft.businessTypes.length || draft.goals.length || draft.resources.length || draft.note)) setSel(draft);
    else if (p.intent) setSel({ businessTypes: p.intent.businessTypes, goals: p.intent.goals, resources: p.intent.resources, details: p.intent.details ?? {}, note: p.intent.note ?? '', state: p.intent.state ?? p.state ?? '' });
    else setSel({ ...EMPTY, businessTypes: p.suggested.businessTypes, goals: p.suggested.goals, resources: p.suggested.resources, state: p.state ?? '' });
    if (p.intent) setIntentId(p.intent.id);
    setReady(true);
  }, [profile.data, ready]);
  useEffect(() => { if (ready) { try { localStorage.setItem(DRAFT_KEY, JSON.stringify(sel)); } catch { /* ignore */ } } }, [sel, ready]);

  // Instant results: debounced; an older answer never replaces a newer one.
  useEffect(() => {
    if (!ready) return;
    const n = ++seq.current;
    setBusy(true);
    const h = setTimeout(async () => {
      try {
        const r = await api.post<Result>('/collab/matches/preview', { ...payload(sel) });
        if (n === seq.current) { setResult(r); setErr(null); }
      } catch (e) { if (n === seq.current) setErr((e as Error).message); }
      finally { if (n === seq.current) setBusy(false); }
    }, 350);
    return () => clearTimeout(h);
  }, [sel, ready]);

  const payload = (s: Sel) => ({ businessTypes: s.businessTypes, goals: s.goals, resources: s.resources, details: s.details, ...(s.note.trim() ? { note: s.note.trim() } : {}), ...(s.state ? { state: s.state } : {}) });
  const nothing = !sel.businessTypes.length && !sel.goals.length && !sel.resources.length && !sel.note.trim();

  async function findBest() {
    if (nothing) { setErr('Choose at least one thing you do, a goal or something you have.'); return; }
    setSearching(true); setErr(null);
    try {
      const i = intentId
        ? await api.request<{ id: string }>('PATCH', `/collab/intents/${intentId}`, payload(sel))
        : await api.post<{ id: string }>('/collab/intents', payload(sel));
      setIntentId(i.id);
      const r = await api.post<Result>('/collab/matches/search', { intentId: i.id });
      seq.current++; setResult(r); setTab('rec'); setSavedSearch(false);
      try { localStorage.removeItem(DRAFT_KEY); } catch { /* ignore */ }
      resultsRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
    } catch (e) { setErr((e as Error).message); }
    finally { setSearching(false); }
  }
  async function saveSearch() {
    if (!intentId) return;
    try { await api.post('/collab/searches/save', { intentId, alerts: true }); setSavedSearch(true); } catch (e) { setErr((e as Error).message); }
  }
  const reset = () => { setSel({ ...EMPTY, state: sel.state }); setIntentId(intentId); setResult(null); setSavedSearch(false); try { localStorage.removeItem(DRAFT_KEY); } catch { /* ignore */ } };

  const rec = useMemo(() => (result?.programs ?? []).filter((p) => p.fit && p.fit !== 'none'), [result]);
  const found = rec.filter((p) => p.eligible).length + (result?.offers.length ?? 0);
  const best = rec.filter((p) => p.eligible && p.actionable && (p.fit === 'strong' || p.fit === 'good')).length;
  const showEnergy = sel.goals.some((g) => (ENERGY_GOALS as readonly string[]).includes(g));

  return (
    <div className="cz-finder" data-finder>
      <section className="cz-finder-hero" aria-label="Let’s collaborate">
        <img src={photo('energy-solar-sky')} alt="" aria-hidden className="cz-finder-hero-img" />
        <div className="cz-finder-hero-icon" aria-hidden><Icon name="teams" size={40} /></div>
        <div className="cz-finder-hero-text">
          <h1>Let’s collaborate</h1>
          <p>Tell us what you do, what you want to achieve, and what you have.</p>
          <p className="cz-finder-hero-accent">We’ll match you with the right business, energy and growth opportunities.</p>
        </div>
        <ul className="cz-finder-hero-checks" aria-label="What you can find">
          {['Business growth', 'Energy savings', 'New markets', 'Trusted partners'].map((x) => <li key={x}><Icon name="success" size={16} />{x}</li>)}
          <li><Link href="/profile/whatsapp" className="cz-finder-wa">Use Collab on WhatsApp →</Link></li>
        </ul>
      </section>

      {profile.data?.missing.length ? <div style={{ marginBottom: 12 }}><Alert tone="info" title="Complete your profile to apply">Still needed: {profile.data.missing.join(', ')}. <Link href="/onboarding/kyc">Finish verification</Link> — you can explore everything meanwhile.</Alert></div> : null}

      <div className="cz-finder-grid">
        <form className="cz-finder-form cz-card" onSubmit={(e) => { e.preventDefault(); void findBest(); }} aria-label="Tell us about your business">
          {!ready ? <Skeleton height={520} /> : <>
            <Step n={1} title="What do you do?" hint="Select your business type">
              <Cards items={FINDER_BUSINESS_TYPES.filter((b) => b.primary)} more={FINDER_BUSINESS_TYPES.filter((b) => !b.primary)} moreLabel="More business types" selected={sel.businessTypes} onToggle={(c) => setSel({ ...sel, businessTypes: toggle(sel.businessTypes, c) })} group="business type" />
              {profile.data?.suggested.source.length && !profile.data.intent ? <p className="cz-finder-hint">Pre-selected from {profile.data.suggested.source.join(' and ')}. Change anything.</p> : null}
            </Step>
            <Step n={2} title="Why do you want to collaborate?" hint="Select one or more">
              <Pills items={contextual(FINDER_GOALS, sel.businessTypes)} selected={sel.goals} onToggle={(c) => setSel({ ...sel, goals: toggle(sel.goals, c) })} first={6} />
            </Step>
            <Step n={3} title="What do you have?" hint="Select all that apply">
              <Cards items={contextual(FINDER_RESOURCES, sel.businessTypes).slice(0, 8)} more={contextual(FINDER_RESOURCES, sel.businessTypes).slice(8)} moreLabel="More resources" selected={sel.resources} onToggle={(c) => setSel({ ...sel, resources: toggle(sel.resources, c) })} group="resource" compact />
              <MoreDetails sel={sel} setSel={setSel} energy={showEnergy} />
            </Step>
            <Step n={4} title="Tell us more" hint="Optional">
              <NoteBox value={sel.note} onChange={(note) => setSel({ ...sel, note })} />
              <div className="cz-finder-state">
                <Select label="Your state" value={sel.state} onChange={(e) => setSel({ ...sel, state: e.target.value })} placeholder="Any state" options={OPS_STATES.map(([c, n]) => ({ value: c, label: n }))} hint="Some programmes run only in certain states." />
              </div>
            </Step>
            {err && <Alert tone="danger">{err}</Alert>}
            <div className="cz-finder-actions">
              <Button type="submit" className="cz-finder-go" loading={searching}><Icon name="sparkles" size={18} />Find my best collaborations<Icon name="arrow" size={18} /></Button>
              <Button type="button" variant="secondary" onClick={reset}>Reset</Button>
            </div>
          </>}
        </form>

        <div className="cz-finder-results" ref={resultsRef}>
          <section className="cz-card cz-finder-panel" aria-label="AI match results" aria-busy={busy}>
            <header className="cz-finder-panel-head">
              <h2><Icon name="sparkles" size={20} />AI match results</h2>
              <span className="cz-finder-badge">{result?.saved ? `Saved · v${result.run?.intentVersion}` : 'Based on your selections'}</span>
            </header>
            <div className="cz-finder-summary" role="status">
              <Icon name="verify" size={26} />
              <span>{!result ? 'Loading collaboration options…' : nothing ? 'Popular collaboration options. Choose what you do to see your matches.' : found ? <>We found <strong>{best || found}</strong> {best ? 'high-potential ' : ''}collaboration option{(best || found) === 1 ? '' : 's'} for your business{best && found > best ? <> — plus {found - best} more to explore</> : null}.</> : 'Nothing fits yet — try another goal or resource, or see all options.'}</span>
            </div>
            {result?.inferred.labels.length ? <p className="cz-finder-hint">From your description we also read: {result.inferred.labels.join(', ')} {result.inferred.engine === 'rules+ai' ? '(AI-assisted)' : '(keyword rules)'} — these add ranking only; requirements use your selections.</p> : null}
            <div className="cz-finder-tabs" role="tablist" aria-label="Results">
              <button role="tab" aria-selected={tab === 'rec'} onClick={() => setTab('rec')}>Recommended for me{result && !nothing ? ` (${found})` : ''}</button>
              <button role="tab" aria-selected={tab === 'all'} onClick={() => setTab('all')}>All collaboration options</button>
              <button role="tab" aria-selected={tab === 'apps'} onClick={() => setTab('apps')}>My applications{apps.data?.length ? ` (${apps.data.length})` : ''}</button>
            </div>
            <div role="tabpanel" className="cz-finder-list">
              {!result ? <Skeleton height={400} /> : tab === 'apps' ? <MyApps apps={apps.data} /> : (() => {
                const list = tab === 'all' ? [...(result.programs ?? [])].sort((a, b) => Number(b.accepting) - Number(a.accepting) || a.title.localeCompare(b.title)) : nothing ? result.programs.filter((p) => p.accepting).slice(0, 8) : rec;
                return <>
                  {list.length ? list.map((p) => <ProgramCard key={p.code} p={p} onApply={setApplyTo} onWatch={() => undefined} top={tab === 'rec' && !nothing && p === list[0] && !!p.eligible} />)
                    : <EmptyState title="No matches yet" icon="sparkles">Pick a goal or something you have — or open <button className="cz-link" onClick={() => setTab('all')}>all collaboration options</button>.</EmptyState>}
                  {tab === 'rec' && result.offers.length > 0 && <>
                    <h3 className="cz-finder-sub">Live business offers</h3>
                    {result.offers.map((o) => <OfferCard key={o.id} o={o} />)}
                  </>}
                  {tab === 'rec' && !!result.notices?.length && <>
                    <h3 className="cz-finder-sub">From official sources</h3>
                    <NoticeList items={result.notices} />
                  </>}
                </>;
              })()}
            </div>
            {result?.saved && intentId && <div className="cz-finder-save">
              {savedSearch ? <span><Icon name="success" size={16} /> Search saved — we’ll tell you when new programmes or offers match.</span>
                : <Button size="sm" variant="secondary" onClick={() => void saveSearch()}><Icon name="bell" size={16} />Save search and get alerts</Button>}
            </div>}
            <p className="cz-finder-note">{result?.note}</p>
          </section>
        </div>
      </div>

      {ready && <div className="cz-finder-sticky"><Button className="cz-finder-go" loading={searching} onClick={() => void findBest()}><Icon name="sparkles" size={16} />Find matches</Button>
        <button type="button" className="cz-finder-jump" onClick={() => resultsRef.current?.scrollIntoView({ behavior: 'smooth' })}>{found} result{found === 1 ? '' : 's'} ↓</button></div>}

      {applyTo && <ApplyDialog p={applyTo} intentId={intentId} runId={result?.run?.id} city={profile.data?.org.city ?? null} onClose={() => setApplyTo(null)} onDone={() => { setApplyTo(null); apps.reload(); setTab('apps'); seq.current++; setSel({ ...sel }); }} />}
    </div>
  );
}

function Step({ n, title, hint, children }: { n: number; title: string; hint: string; children: React.ReactNode }) {
  const id = `finder-step-${n}`;
  return (
    <fieldset className="cz-finder-step" aria-labelledby={id}>
      <legend id={id}><span className="cz-finder-n" aria-hidden>{n}</span><strong>{title}</strong> <span className="cz-finder-hint-inline">({hint})</span></legend>
      {children}
    </fieldset>
  );
}

function Cards({ items, more, moreLabel, selected, onToggle, group, compact }: { items: readonly { code: string; label: string; icon: string }[]; more: readonly { code: string; label: string; icon: string }[]; moreLabel: string; selected: string[]; onToggle: (c: string) => void; group: string; compact?: boolean }) {
  const [open, setOpen] = useState(false);
  const extraSel = more.filter((m) => selected.includes(m.code));
  const shown = open ? [...items, ...more] : [...items, ...extraSel];
  return (
    <>
      <div className={`cz-finder-cards${compact ? ' cz-finder-cards-compact' : ''}`}>
        {shown.map((b) => (
          <button key={b.code} type="button" className="cz-finder-card" aria-pressed={selected.includes(b.code)} onClick={() => onToggle(b.code)} data-code={b.code}>
            <Icon name={b.icon as IconName} size={compact ? 20 : 28} /><span>{b.label}</span>
            {selected.includes(b.code) && <span className="cz-finder-tick" aria-hidden><Icon name="check" size={12} /></span>}
          </button>
        ))}
      </div>
      {more.length > 0 && <button type="button" className="cz-finder-more" aria-expanded={open} onClick={() => setOpen(!open)}>{open ? 'Show fewer' : `${moreLabel} (${more.length})`}</button>}
      <span className="cz-sr-only" aria-live="polite">{selected.length} {group}{selected.length === 1 ? '' : 's'} selected</span>
    </>
  );
}

function Pills({ items, selected, onToggle, first }: { items: readonly { code: string; label: string }[]; selected: string[]; onToggle: (c: string) => void; first: number }) {
  const [all, setAll] = useState(false);
  const shown = all ? items : [...items.slice(0, first), ...items.slice(first).filter((g) => selected.includes(g.code))];
  return (
    <>
      <div className="cz-finder-pills">
        {shown.map((g) => (
          <label key={g.code} className="cz-finder-pill" data-on={selected.includes(g.code) || undefined}>
            <input type="checkbox" checked={selected.includes(g.code)} onChange={() => onToggle(g.code)} />
            <span className="cz-finder-box" aria-hidden>{selected.includes(g.code) && <Icon name="check" size={12} />}</span>{g.label}
          </label>
        ))}
      </div>
      {items.length > first && <button type="button" className="cz-finder-more" aria-expanded={all} onClick={() => setAll(!all)}>{all ? 'Show fewer goals' : `Show all ${items.length} goals`}</button>}
    </>
  );
}

function MoreDetails({ sel, setSel, energy }: { sel: Sel; setSel: (s: Sel) => void; energy: boolean }) {
  const keys = [...sel.resources.filter((r) => RESOURCE_DETAILS[r]), ...(energy ? ['energy'] : [])];
  if (!keys.length) return null;
  const label = (k: string) => (k === 'energy' ? 'Your electricity' : FINDER_RESOURCES.find((r) => r.code === k)?.label ?? k);
  const set = (k: string, f: DetailField, v: string) => {
    const cur = { ...(sel.details[k] ?? {}) };
    if (v === '') delete cur[f.key]; else cur[f.key] = f.type === 'number' ? Number(v) : v;
    setSel({ ...sel, details: { ...sel.details, [k]: cur } });
  };
  return (
    <div className="cz-finder-details">
      {keys.map((k) => (
        <details key={k} className="cz-finder-detail">
          <summary>Add details for {label(k).toLowerCase()} <span className="cz-muted">(optional)</span></summary>
          <div className="cz-finder-detail-grid">
            {RESOURCE_DETAILS[k].map((f) => f.type === 'select'
              ? <Select key={f.key} label={f.label} value={String(sel.details[k]?.[f.key] ?? '')} placeholder="Choose" options={(f.options ?? []).map((o) => ({ value: o, label: o }))} onChange={(e) => set(k, f, e.target.value)} />
              : <TextInput key={f.key} label={f.unit ? `${f.label} (${f.unit})` : f.label} type={f.type === 'number' ? 'number' : 'text'} min={f.type === 'number' ? 0 : undefined} value={String(sel.details[k]?.[f.key] ?? '')} onChange={(e) => set(k, f, e.target.value)} />)}
          </div>
        </details>
      ))}
    </div>
  );
}

type Rec = { lang: string; interimResults: boolean; continuous: boolean; start(): void; stop(): void; onresult: ((e: { resultIndex: number; results: ArrayLike<ArrayLike<{ transcript: string }> & { isFinal: boolean }> }) => void) | null; onend: (() => void) | null };
const recognizer = (): (new () => Rec) | null => (typeof window === 'undefined' ? null : ((window as unknown as Record<string, unknown>).SpeechRecognition ?? (window as unknown as Record<string, unknown>).webkitSpeechRecognition) as (new () => Rec) | null) ?? null;
function NoteBox({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  const [listening, setListening] = useState(false);
  const rec = useRef<Rec | null>(null);
  const [canSpeak, setCanSpeak] = useState(false);
  useEffect(() => setCanSpeak(!!recognizer()), []);
  const toggleMic = () => {
    if (listening) { rec.current?.stop(); return; }
    const R = recognizer(); if (!R) return;
    const r = new R(); r.lang = 'en-IN'; r.interimResults = false; r.continuous = false;
    r.onresult = (e) => { const t = Array.from({ length: e.results.length - e.resultIndex }, (_, i) => e.results[e.resultIndex + i][0].transcript).join(' '); onChange(`${value}${value ? ' ' : ''}${t}`.slice(0, 500)); };
    r.onend = () => setListening(false);
    rec.current = r; setListening(true); r.start();
  };
  return (
    <div className="cz-finder-note-box">
      <TextArea label="Describe your business in your own words" rows={3} maxLength={500} value={value} onChange={(e) => onChange(e.target.value)}
        placeholder="Example: We manufacture steel structures, have available production capacity and want solar project supply opportunities and lower electricity costs." />
      <div className="cz-finder-note-meta">
        {canSpeak && <button type="button" className="cz-finder-mic" aria-pressed={listening} onClick={toggleMic} title="Dictate using your browser’s speech recognition"><Icon name={listening ? 'mic-off' : 'mic'} size={16} />{listening ? 'Stop' : 'Speak'}</button>}
        <span className="cz-muted">{value.length} / 500</span>
      </div>
    </div>
  );
}

function ProgramCard({ p, onApply, onWatch, top }: { p: FinderProgram; onApply: (p: FinderProgram) => void; onWatch: () => void; top: boolean }) {
  const [watching, setWatching] = useState(!!p.watching);
  const watch = async () => { try { await api.post(`/collab/programs/${p.code}/notify`, { on: !watching }); setWatching(!watching); onWatch(); } catch { /* shown on retry */ } };
  const action = (() => {
    if (p.application) return <ButtonLink size="sm" variant="secondary" href={`/collab/applications/${p.application.id}`}>View application</ButtonLink>;
    if (!p.accepting) return <Button size="sm" variant="secondary" onClick={() => void watch()} aria-pressed={watching}><Icon name="bell" size={14} />{watching ? 'Notifying you' : 'Notify me'}</Button>;
    if (p.eligible === false && p.missing?.some((m) => m.startsWith('You need'))) return <ButtonLink size="sm" variant="secondary" href={p.href}>View details →</ButtonLink>;
    if (p.requiresVerified && p.missing?.includes('Verify your business to apply')) return <ButtonLink size="sm" variant="secondary" href="/onboarding/kyc">Verify to {p.action.toLowerCase()}</ButtonLink>;
    if (p.kind === 'module') return <ButtonLink size="sm" variant="secondary" href={p.href}>{p.action} →</ButtonLink>;
    if (p.applyHref) return <ButtonLink size="sm" variant="secondary" href={p.applyHref}>{p.action} →</ButtonLink>;
    return <Button size="sm" variant="secondary" onClick={() => onApply(p)}>{p.action} →</Button>;
  })();
  return (
    <article className="cz-finder-result" data-program={p.code} aria-label={p.title}>
      <img src={imgFor(p)} alt="" aria-hidden className="cz-finder-result-img" loading="lazy" />
      <div className="cz-finder-result-body">
        <div className="cz-finder-result-head">
          <h3><Link href={p.href}>{p.title}</Link></h3>
          {top && <span className="cz-finder-tag" data-tone="green">Top match</span>}
          {p.fit && p.fit !== 'none' && !top && <span className="cz-finder-tag" data-tone={p.fit === 'strong' ? 'green' : 'blue'}>{p.fitLabel}</span>}
          <span className="cz-finder-tag" data-tone={TONE[p.status]}>{p.statusLabel}</span>
        </div>
        <p className="cz-finder-result-sum">{p.summary}</p>
        <ul className="cz-finder-benefits" aria-label="Benefits">{p.benefits.map((b) => <li key={b}>{b}</li>)}</ul>
        {(p.reasons?.length || p.missing?.length || p.blockers?.length) ? (
          <details className="cz-finder-why">
            <summary>Why this {p.eligible ? 'matched' : 'may not fit yet'}</summary>
            <ul aria-label="Why this matched">{p.reasons?.map((r) => <li key={r.code + r.text}>✓ {r.text}</li>)}</ul>
            {[...(p.blockers ?? []), ...(p.missing ?? [])].map((m) => <p key={m} className="cz-finder-missing">• {m}</p>)}
            <p className="cz-muted" style={{ fontSize: 12 }}>{p.company} · {p.model} · {p.coverage} · Eligibility: {p.eligibility}{p.terms ? ` · ${p.terms}` : ''}</p>
            {p.alternative && <p className="cz-muted" style={{ fontSize: 12.5 }}>Open now instead: <strong>{p.alternative.title}</strong></p>}
          </details>
        ) : null}
      </div>
      <div className="cz-finder-result-act">{action}</div>
    </article>
  );
}

function OfferCard({ o }: { o: Offer }) {
  return (
    <article className="cz-finder-result cz-finder-offer" data-offer-id={o.id} aria-label={o.title}>
      <div className="cz-finder-offer-icon" aria-hidden><Icon name="briefcase" size={22} /></div>
      <div className="cz-finder-result-body">
        <div className="cz-finder-result-head"><h3><Link href={o.href}>{o.title}</Link></h3><span className="cz-finder-tag" data-tone="blue">{o.category}</span>{o.regulated && <span className="cz-finder-tag" data-tone="amber">Discovery only</span>}</div>
        <p className="cz-finder-result-sum">{o.summary}</p>
        <p className="cz-muted cz-row" style={{ fontSize: 12.5, margin: 0, gap: 6, alignItems: 'center', flexWrap: 'wrap' }}>{o.publisher} · {[o.city, o.region].filter(Boolean).join(', ') || o.sector}<TrustBadge t={o.trust} /></p>
        <ul className="cz-finder-reasons" aria-label="Why this matched">{o.reasons.map((r) => <li key={r.code}>✓ {r.text}</li>)}</ul>
      </div>
      <div className="cz-finder-result-act"><ButtonLink size="sm" variant="secondary" href={o.href}>View offer →</ButtonLink></div>
    </article>
  );
}

function MyApps({ apps }: { apps: App[] | undefined }) {
  if (!apps) return <Skeleton height={200} />;
  if (!apps.length) return <EmptyState title="No applications yet" icon="documents">Apply to an open programme from your recommendations — its status shows here.</EmptyState>;
  return <ul className="cz-finder-apps">{apps.map((a) => (
    <li key={a.id}><img src={photo(a.program.photo)} alt="" aria-hidden /><div><Link href={`/collab/applications/${a.id}`}><strong>{a.program.title}</strong></Link><span className="cz-muted">{a.code} · {a.program.company}</span></div>
      <span className="cz-finder-tag" data-tone={['approved', 'activated', 'eligible'].includes(a.status) ? 'green' : ['rejected', 'ineligible', 'withdrawn'].includes(a.status) ? 'grey' : a.status === 'documents_required' ? 'amber' : 'blue'}>{a.statusLabel}</span></li>
  ))}</ul>;
}

export function ApplyDialog({ p, intentId, runId, city, onClose, onDone }: { p: FinderProgram; intentId: string | null; runId?: string; city: string | null; onClose: () => void; onDone: () => void }) {
  const [answers, setAnswers] = useState<Record<string, string>>(() => (city ? { city } : ({} as Record<string, string>)));
  const [consent, setConsent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<{ message: string; problems?: string[] } | null>(null);
  const [done, setDone] = useState<{ code: string; id: string } | null>(null);
  const submit = async (submitNow: boolean) => {
    setBusy(true); setErr(null);
    try {
      const body = { programCode: p.code, answers: Object.fromEntries(p.questions.map((q) => [q.key, q.type === 'number' && answers[q.key] ? Number(answers[q.key]) : answers[q.key] ?? ''])), consent, submit: submitNow, ...(intentId ? { intentId } : {}), ...(runId ? { runId } : {}) };
      const r = await api.post<{ id: string; code: string }>('/collab/applications', body, true);
      setDone(r);
    } catch (e) {
      const b = (e as { body?: { message?: string; problems?: string[] } }).body;
      setErr({ message: b?.message ?? (e as Error).message, problems: b?.problems });
    } finally { setBusy(false); }
  };
  return (
    <Dialog open onClose={onClose} title={done ? 'Application sent' : `${p.action}: ${p.title}`}>
      {done ? <div className="cz-stack">
        <Alert tone="success" title={`Reference ${done.code}`}>{p.company} will review it. You’ll be notified at each step; it also appears under My applications and in your action plan.</Alert>
        <div className="cz-row" style={{ gap: 8 }}><ButtonLink href={`/collab/applications/${done.id}`}>Track application</ButtonLink><Button variant="secondary" onClick={onDone}>Back to results</Button></div>
      </div> : <form className="cz-stack" onSubmit={(e) => { e.preventDefault(); void submit(true); }}>
        <p className="cz-muted" style={{ margin: 0 }}>{p.summary}</p>
        <p style={{ margin: 0, fontSize: 13.5 }}><strong>Eligibility:</strong> {p.eligibility}{p.terms ? <><br /><strong>Terms:</strong> {p.terms}</> : null}</p>
        {p.documents.length > 0 && <p style={{ margin: 0, fontSize: 13.5 }}><strong>Documents you may be asked for:</strong> {p.documents.join(', ')}</p>}
        <p className="cz-muted" style={{ margin: 0, fontSize: 13 }}>Your verified business name, city, GSTIN and sectors are reused from your profile — only the questions below are new.</p>
        {p.questions.map((q) => q.type === 'textarea'
          ? <TextArea key={q.key} label={`${q.label}${q.required ? '' : ' (optional)'}`} rows={3} value={answers[q.key] ?? ''} onChange={(e) => setAnswers({ ...answers, [q.key]: e.target.value })} />
          : q.type === 'select' ? <Select key={q.key} label={q.label} value={answers[q.key] ?? ''} placeholder="Choose" options={(q.options ?? []).map((o) => ({ value: o, label: o }))} onChange={(e) => setAnswers({ ...answers, [q.key]: e.target.value })} />
          : <TextInput key={q.key} label={`${q.label}${q.required ? '' : ' (optional)'}`} type={q.type === 'number' ? 'number' : 'text'} value={answers[q.key] ?? ''} onChange={(e) => setAnswers({ ...answers, [q.key]: e.target.value })} />)}
        <Checkbox label={<>I agree to share my business profile and these answers with {p.company} for this application.</>} checked={consent} onChange={(e) => setConsent(e.target.checked)} />
        {err && <Alert tone="danger" title={err.message}>{err.problems?.length ? <ul style={{ margin: 0 }}>{err.problems.map((x) => <li key={x}>{x}</li>)}</ul> : null}</Alert>}
        <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}>
          <Button type="submit" loading={busy} disabled={!consent}>Submit application</Button>
          <Button type="button" variant="secondary" disabled={!consent || busy} onClick={() => void submit(false)}>Save as draft</Button>
          <Button type="button" variant="ghost" onClick={onClose}>Cancel</Button>
        </div>
      </form>}
    </Dialog>
  );
}
