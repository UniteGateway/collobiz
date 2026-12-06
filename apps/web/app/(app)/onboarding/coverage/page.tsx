'use client';
import { useEffect, useState } from 'react';
import { Alert, Button, Card, Checkbox, ChipSelect, LoadingState } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { api } from '@/lib/api';
import { useMutation, useQuery } from '@/lib/hooks';
import { useOnboarding } from '@/lib/onboarding';
import { COUNTRIES, INDIA_STATES } from '@/lib/regions';

/** Screen 017 — Geographical Coverage Selection: Indian states and international markets you can serve. */
export default function CoveragePage() {
  const { goNext, locked } = useOnboarding();
  const prof = useQuery<any>('/profile');
  const [regions, setRegions] = useState<string[]>([]);
  const [travel, setTravel] = useState(false);
  useEffect(() => {
    const p = prof.data?.profile;
    if (p) { setRegions(p.regions ?? []); setTravel(!!p.willingToTravel); }
  }, [prof.data]);
  const m = useMutation(async () => { await api.put('/onboarding/coverage', { regions, willingToTravel: travel }); goNext('coverage'); return true; });
  if (prof.loading) return <Screen id="017"><LoadingState /></Screen>;
  const india = new Set(INDIA_STATES.map(([c]) => c));
  const setPart = (keep: (c: string) => boolean) => (v: string[]) => setRegions([...regions.filter((c) => !keep(c)), ...v]);
  return (
    <Screen id="017" description="Where you can deliver work. Opportunities and partner matches use this, so pick every state and market you can actually serve.">
      <Card>
        {m.error && <Alert tone="danger">{m.fieldErrors.regions ? 'Select at least one state or market.' : m.error}</Alert>}
        <form noValidate onSubmit={(e) => { e.preventDefault(); m.run(); }}>
          <ChipSelect legend="States in India" value={regions.filter((c) => india.has(c))} onChange={setPart((c) => india.has(c))} options={INDIA_STATES.map(([value, label]) => ({ value, label }))} />
          <ChipSelect legend="International markets" value={regions.filter((c) => !india.has(c))} onChange={setPart((c) => !india.has(c))} options={COUNTRIES.map(([value, label]) => ({ value, label }))} />
          <Checkbox label="Willing to travel or mobilise to other locations" checked={travel} onChange={(e) => setTravel(e.target.checked)} />
          <Button type="submit" loading={m.pending} disabled={locked}>Save and continue</Button>
        </form>
      </Card>
    </Screen>
  );
}
