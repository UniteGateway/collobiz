import { useEffect, useRef, useState } from 'react';
import { Pressable, Switch, Text, View } from 'react-native';
import { useRouter } from 'expo-router';
import { FINDER_BUSINESS_TYPES, FINDER_GOALS, FINDER_RESOURCES, FIT_NOTE, contextual } from '@collabiz/types';
import { Button, Card, Chips, Field, Loading, Notice, Row, ScreenView, Section, Tag, theme } from '@/components/ui';
import { api } from '@/api';
import { useAction, useApi } from '@/hooks';
import { send } from '@/collab';

interface Program {
  code: string; title: string; company: string; summary: string; kind: 'module' | 'programme'; href: string; applyHref: string | null; action: string; status: string; statusLabel: string; accepting: boolean;
  fit?: string; fitLabel?: string; eligible?: boolean; actionable?: boolean; reasons?: { text: string }[]; missing?: string[]; questions: { key: string; label: string; type: string; required?: boolean }[];
  application?: { id: string; code: string; statusLabel: string } | null; eligibility: string;
}
interface Result { programs: Program[]; offers: { id: string; title: string; category: string; reasons: { text: string }[] }[] }
interface Profile { intent: { id: string; businessTypes: string[]; goals: string[]; resources: string[]; note: string | null } | null; suggested: { businessTypes: string[]; goals: string[]; resources: string[] }; org: { city: string | null } }

/** Smart Collab Finder (native): the same choices and explained results as the web; apply to open programmes from here. */
export default function Finder() {
  const router = useRouter();
  const prof = useApi<Profile>('/collab/finder/profile');
  const [types, setTypes] = useState<string[]>([]);
  const [goals, setGoals] = useState<string[]>([]);
  const [res, setRes] = useState<string[]>([]);
  const [note, setNote] = useState('');
  const [more, setMore] = useState(false);
  const [ready, setReady] = useState(false);
  const [result, setResult] = useState<Result | null>(null);
  const [open, setOpen] = useState<Program | null>(null);
  const seq = useRef(0);
  useEffect(() => {
    if (ready || !prof.data) return;
    const s = prof.data.intent ?? prof.data.suggested;
    setTypes(s.businessTypes); setGoals(s.goals); setRes(s.resources); setNote(prof.data.intent?.note ?? ''); setReady(true);
  }, [prof.data, ready]);
  useEffect(() => {
    if (!ready) return;
    const n = ++seq.current;
    const h = setTimeout(() => { api.post<Result>('/collab/matches/preview', { businessTypes: types, goals, resources: res, ...(note.trim() ? { note: note.trim() } : {}) }).then((r) => { if (n === seq.current) setResult(r); }).catch(() => undefined); }, 400);
    return () => clearTimeout(h);
  }, [types, goals, res, note, ready]);
  const save = useAction(async () => {
    const body = { businessTypes: types, goals, resources: res, ...(note.trim() ? { note: note.trim() } : {}) };
    const i = prof.data?.intent ? await api.request<{ id: string }>('PATCH', `/collab/intents/${prof.data.intent.id}`, body) : await api.post<{ id: string }>('/collab/intents', body);
    const r = await api.post<Result>('/collab/matches/search', { intentId: i.id });
    seq.current++; setResult(r); await prof.reload();
  });
  if (prof.loading && !prof.data) return <Loading />;
  const rec = (result?.programs ?? []).filter((p) => p.fit && p.fit !== 'none');
  const shownTypes = more ? FINDER_BUSINESS_TYPES : FINDER_BUSINESS_TYPES.filter((b) => b.primary || types.includes(b.code));
  return (
    <ScreenView id="collab" eyebrow="COLLAB" title="Let’s collaborate" subtitle="Tell us what you do, what you want to achieve and what you have. We match you with programmes and offers — and say why.">
      <Section title="1 · What do you do?">
        <View style={{ padding: 12 }}><Chips options={shownTypes.map((b) => ({ value: b.code, label: b.label }))} value={types} onChange={setTypes} />
          <Pressable onPress={() => setMore(!more)} accessibilityRole="button"><Text style={{ color: theme.colors.navy700, fontWeight: '600', marginTop: 8 }}>{more ? 'Show fewer' : 'More business types'}</Text></Pressable></View>
      </Section>
      <Section title="2 · Why do you want to collaborate?">
        <View style={{ padding: 12 }}><Chips options={contextual(FINDER_GOALS, types).map((g) => ({ value: g.code, label: g.label }))} value={goals} onChange={setGoals} /></View>
      </Section>
      <Section title="3 · What do you have?">
        <View style={{ padding: 12 }}><Chips options={contextual(FINDER_RESOURCES, types).map((r) => ({ value: r.code, label: r.label }))} value={res} onChange={setRes} /></View>
      </Section>
      <Card title="4 · Tell us more (optional)"><Field label="Describe your business" value={note} onChangeText={setNote} multiline maxLength={500} placeholder="We manufacture steel structures and want solar supply work and lower power costs." /></Card>
      {save.error && <Notice tone="danger">{save.error}</Notice>}
      <Button title="Find my best collaborations" variant="accent" loading={save.busy} onPress={() => void save.run()} testID="finder-go" />
      <Section title={`AI match results${rec.length ? ` (${rec.length})` : ''}`} footer={FIT_NOTE}>
        {!result ? <Row icon="sparkles-outline" title="Loading…" /> : (rec.length ? rec : result.programs.filter((p) => p.accepting).slice(0, 6)).map((p) => (
          <Row key={p.code} testID={`program-${p.code}`} icon={p.actionable ? 'checkmark-circle-outline' : 'time-outline'} title={p.title}
            subtitle={`${p.fitLabel ?? ''}${p.fitLabel ? ' · ' : ''}${p.statusLabel}${p.reasons?.[0] ? ` · ${p.reasons[0].text}` : ''}`} onPress={() => setOpen(p)} chevron />
        ))}
        {result?.offers.map((o) => <Row key={o.id} icon="briefcase-outline" title={o.title} subtitle={`${o.category} · ${o.reasons[0]?.text ?? ''}`} onPress={() => router.push(`/business-offers/${o.id}` as never)} chevron />)}
      </Section>
      {open && <Details p={open} city={prof.data?.org.city ?? null} intentId={prof.data?.intent?.id ?? null} onClose={() => setOpen(null)} />}
    </ScreenView>
  );
}

function Details({ p, city, intentId, onClose }: { p: Program; city: string | null; intentId: string | null; onClose: () => void }) {
  const [answers, setAnswers] = useState<Record<string, string>>(city ? { city } : {});
  const [consent, setConsent] = useState(false);
  const [done, setDone] = useState<string | null>(null);
  const apply = useAction(async () => {
    const r = await send<{ code: string }>('/collab/applications', { programCode: p.code, answers: Object.fromEntries(p.questions.map((q) => [q.key, q.type === 'number' && answers[q.key] ? Number(answers[q.key]) : answers[q.key] ?? ''])), consent, ...(intentId ? { intentId } : {}) });
    setDone(r.code);
  });
  const canApply = p.kind === 'programme' && !p.applyHref && p.actionable && !p.application;
  return (
    <Card title={p.title} action={<Pressable onPress={onClose} accessibilityRole="button" accessibilityLabel="Close"><Text style={{ color: theme.colors.navy700, fontWeight: '600' }}>Close</Text></Pressable>}>
      <View style={{ gap: 8 }}>
        <View style={{ flexDirection: 'row', gap: 6, flexWrap: 'wrap' }}><Tag tone={p.accepting ? 'green' : 'neutral'}>{p.statusLabel}</Tag>{p.fitLabel ? <Tag tone="navy">{p.fitLabel}</Tag> : null}</View>
        <Text style={{ color: theme.colors.navy900 }}>{p.summary}</Text>
        <Text style={{ color: theme.colors.grey600, fontSize: 13 }}>Eligibility: {p.eligibility}</Text>
        {p.reasons?.map((r) => <Text key={r.text} style={{ color: '#166534', fontSize: 13 }}>✓ {r.text}</Text>)}
        {p.missing?.map((m) => <Text key={m} style={{ color: '#92400e', fontSize: 13 }}>• {m}</Text>)}
        {done ? <Notice tone="success" title={`Reference ${done}`}>Your application was sent. Track it on the web under Collab → My applications; updates arrive in your inbox.</Notice>
          : p.application ? <Notice tone="info">Applied ({p.application.code}) — {p.application.statusLabel}.</Notice>
          : canApply ? <>
            {p.questions.map((q) => <Field key={q.key} label={`${q.label}${q.required ? '' : ' (optional)'}`} keyboardType={q.type === 'number' ? 'numeric' : 'default'} multiline={q.type === 'textarea'} value={answers[q.key] ?? ''} onChangeText={(v) => setAnswers({ ...answers, [q.key]: v })} />)}
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}><Switch value={consent} onValueChange={setConsent} accessibilityLabel="Share my business profile with the programme manager" /><Text style={{ flex: 1, fontSize: 13 }}>Share my business profile and these answers with {p.company}</Text></View>
            {apply.error && <Notice tone="danger">{apply.error}</Notice>}
            <Button title="Submit application" onPress={() => void apply.run()} loading={apply.busy} disabled={!consent} testID="finder-apply" />
          </> : <Text style={{ color: theme.colors.grey600, fontSize: 13 }}>{p.kind === 'module' || p.applyHref ? 'Open it on COLLABIZ to continue.' : !p.accepting ? 'Not open for applications yet.' : 'Check what is missing above.'}</Text>}
      </View>
    </Card>
  );
}
