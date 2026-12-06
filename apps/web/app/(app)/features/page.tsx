'use client';
import { useMemo, useState } from 'react';
import Link from 'next/link';
import { Icon, TextInput } from '@collabiz/ui';
import { personaFor } from '@collabiz/types';
import { Screen } from '@/components/Screen';
import { PersonaPicker, usePersona } from '@/components/Persona';
import { useQuery } from '@/lib/hooks';
import { ACCOUNT_KEYS, EVERYDAY, MODULES, NAV_GROUPS, UNITE_GROUPS, UNITE_WORLD_HOME, UNITE_WORLD_MODULE, type Eb5Me, type Module } from '@/lib/navigation';

/** Every COLLABIZ module in one place, grouped by task, in plain words — nothing in the app is more than one click from here. */
export default function AllFeatures() {
  const [q, setQ] = useState('');
  const persona = usePersona();
  const eb5 = useQuery<Eb5Me>('/eb5/me');
  const mine = personaFor(persona.data?.persona);
  const byKey = useMemo(() => Object.fromEntries(MODULES.map((m) => [m.key, m])), []);
  const groups: [string, string[]][] = [
    ['Every day', EVERYDAY],
    ...(mine?.modules.length ? [[`For you · ${mine.label}`, [...mine.modules]] as [string, string[]]] : []),
    ...NAV_GROUPS.map(([t, keys]) => [t, keys] as [string, string[]]),
    ['Unite World', [UNITE_WORLD_MODULE]],
    ...UNITE_GROUPS.map(([t, keys]) => [`Unite World · ${t}`, keys] as [string, string[]]),
    ...(eb5.data?.visible ? [['GO EB5', ['eb5']] as [string, string[]]] : []),
    ['Account & help', ACCOUNT_KEYS],
  ];
  const needle = q.trim().toLowerCase();
  const hit = (m: Module) => !needle || [m.label, m.brand ?? '', m.desc ?? '', ...(m.tabs ?? []).map(([, l]) => l)].join(' ').toLowerCase().includes(needle);
  return (
    <Screen page={{ key: 'features', title: 'All features', access: 'partner' }} eyebrow="COLLABIZ"
      description="Find partners, protect your leads and get paid. Every tool in COLLABIZ is listed here in plain words, grouped by what you want to do.">
      <section className="cz-card" style={{ marginBottom: 18 }} aria-labelledby="who-h">
        <h2 id="who-h" style={{ marginTop: 0 }}>What best describes you?</h2>
        <PersonaPicker />
      </section>
      <div style={{ maxWidth: 420, marginBottom: 14 }}><TextInput label="Search features" placeholder="Solar, commission, tender, invoice…" value={q} onChange={(e) => setQ(e.target.value)} /></div>
      {groups.map(([title, keys]) => {
        const mods = keys.map((k) => byKey[k]).filter((m): m is Module => !!m && hit(m));
        if (!mods.length) return null;
        return (
          <section key={title} className="cz-features-group" aria-label={title}>
            <h2 className="v5-section-title">{title.startsWith('Unite World · ') ? <><Link href={UNITE_WORLD_HOME}>Unite World</Link>{title.slice(11)}</> : title}</h2>
            <div className="cz-features-grid">
              {mods.map((m) => (
                <article key={m.key} className="cz-feature-card" data-testid="feature-card">
                  <Link href={m.home} className="cz-feature-head"><span className="cz-feature-icon"><Icon name={m.icon} size={20} /></span>
                    <span><strong>{m.label}</strong>{m.brand && <small>{m.brand}</small>}</span></Link>
                  <p>{m.desc}</p>
                  {!!m.tabs?.length && <ul>{m.tabs.filter(([h]) => h !== m.home).map(([h, l]) => <li key={h}><Link href={h}>{l}</Link></li>)}</ul>}
                </article>
              ))}
            </div>
          </section>
        );
      })}
    </Screen>
  );
}
