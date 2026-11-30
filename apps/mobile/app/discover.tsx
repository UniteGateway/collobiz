import { useState } from 'react';
import { Linking, Pressable, Text, View } from 'react-native';
import { bieCountryName, countryFlag, QUALITY_NOTE } from '@collabiz/types';
import { Button, Card, Chips, Loading, Notice, ScreenView, Tag, theme } from '@/components/ui';
import { useApi } from '@/hooks';
import { useRouter } from 'expo-router';

interface Item {
  id: string; kind: string; title: string; organisation: string | null; url: string; closesOn: string | null; country: string | null; categories: string[];
  value: string; quality: number; source: string; foundOn: string; summary: string | null; match: { label: string | null; reasons: string[] } | null;
  aiSummary: { text: string; note: string } | null;
}
interface Today { personalised: boolean; newToday: number; categories: { code: string; short: string; count: number }[]; items: Item[]; agents: { active: boolean }[] }
const CATS = [['tender', 'Tenders'], ['energy', 'Energy'], ['subcontracting', 'Subcontract'], ['manufacturing', 'OEM'], ['collaboration', 'Partner'], ['investment', 'Invest'], ['trade', 'Export']] as const;

/** COLLABIZ Business Intelligence Engine (native): today's opportunities from official sources, ranked for the member. */
export default function Discover() {
  const router = useRouter();
  const [cat, setCat] = useState<string[]>([]);
  const q = useApi<Today>('/bie/today', cat[0] ? { category: cat[0] } : undefined);
  const [open, setOpen] = useState<string | null>(null);
  const d = q.data;
  return (
    <ScreenView id="discover" eyebrow="COLLABIZ AI INTELLIGENCE" title="Discover your next big deal" subtitle={`Opportunities from official sources, checked every day${d?.personalised ? ' and ranked for your business' : ''}.`}>
      <Chips options={CATS.map(([value, label]) => ({ value, label: `${label}${d ? ` · ${d.categories.find((c) => c.code === value)?.count ?? 0}` : ''}` }))} value={cat} onChange={(v) => setCat(v.slice(-1))} />
      {!d ? <Loading /> : !d.items.length ? <Notice>No approved opportunities yet — official sources are read every morning and Unite approves what members see.</Notice> : (
        <View style={{ gap: 10 }}>
          <Text style={{ color: theme.colors.grey600 }}>{d.newToday} new in the last 24 hours · {d.agents.filter((a) => a.active).length} of {d.agents.length} agents working</Text>
          {d.items.map((i) => (
            <Card key={i.id}>
              <Pressable onPress={() => setOpen(open === i.id ? null : i.id)} accessibilityRole="button" testID={`bie-${i.id}`}>
                <Text style={{ color: theme.colors.grey600, fontSize: 12.5 }}>{countryFlag(i.country)} {bieCountryName(i.country) ?? 'Country not stated'} · {i.kind === 'award' ? 'Contract awarded' : i.kind === 'tender' ? 'Tender' : i.kind === 'project' ? 'Proposed project' : i.kind === 'post' ? 'Member post' : i.kind === 'offer' ? 'Unite offer' : 'Scheme'}</Text>
                <Text style={{ fontWeight: '700', fontSize: 15, marginTop: 4 }}>{i.title}</Text>
                {i.aiSummary ? <Text style={{ fontSize: 13, marginTop: 6 }}>AI summary (draft): {i.aiSummary.text}</Text> : null}
                <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 6, marginTop: 8 }}>
                  <Tag>{`Value: ${i.value}`}</Tag>
                  <Tag>{`Deadline: ${i.closesOn ?? 'Not disclosed'}`}</Tag>
                  <Tag tone="navy">{`Quality ${i.quality}/100`}</Tag>
                  {i.match?.label ? <Tag tone="green">{i.match.label}</Tag> : null}
                </View>
              </Pressable>
              {open === i.id && (
                <View style={{ gap: 6, marginTop: 8 }}>
                  {i.organisation ? <Text>{i.organisation}</Text> : null}
                  {i.summary ? <Text style={{ fontSize: 13 }}>{i.summary}</Text> : null}
                  {i.match?.reasons.length ? <Text style={{ fontSize: 13 }}>Why it fits: {i.match.reasons.join(' · ')}</Text> : null}
                  <Text style={{ color: theme.colors.grey600, fontSize: 12 }}>Source: {i.source} · found {i.foundOn}. {QUALITY_NOTE}</Text>
                  {i.url.startsWith('/') ? <Button title={i.kind === 'offer' ? 'View offer' : 'Open on COLLABIZ'} onPress={() => router.push(i.url as never)} />
                    : <Button title="Open official notice" icon="open-outline" onPress={() => void Linking.openURL(i.url)} />}
                </View>
              )}
            </Card>
          ))}
        </View>
      )}
    </ScreenView>
  );
}
