'use client';
import Link from 'next/link';
import { Alert, ButtonLink, Icon, type IconName } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { UsHero } from '@/components/UniteSolarSite';
import { photo } from '@/lib/photos';

const OPTIONS: { key: string; title: string; who: string; text: string; icon: IconName; photo: string; cta: [string, string]; more?: [string, string] }[] = [
  { key: 'rooftop', title: 'Rooftop EPC', who: 'Homes, shops, offices, factories', text: 'Own the plant. Unite Solar designs, supplies and installs it; you pay once and save on every bill.', icon: 'roof', photo: 'energy-rooftop-install', cta: ['/unite-solar/join?role=corporate', 'Request a proposal'], more: ['/solar/new?model=epc', 'Partners: build a quote'] },
  { key: 'ppa', title: 'Solar PPA / BOOT', who: 'Businesses with 50 kW or more of roof', text: 'No upfront cost: the plant is built, owned and run on your roof; you buy its power at an agreed tariff for the term.', icon: 'sun', photo: 'energy-panel-roof', cta: ['/unite-solar/join?role=corporate', 'Request a PPA proposal'], more: ['/solar/new?model=ppa', 'Partners: build a PPA quote'] },
  { key: 'oa', title: 'Open access & group captive', who: 'Industries with qualifying contract demand', text: 'Green power from solar and wind parks delivered through the grid, where your state allows open access.', icon: 'zap', photo: 'energy-wind-coast', cta: ['/energy', 'Explore green power'], more: ['/powertrade/power', 'Discounted power via POWERTRADE'] },
  { key: 'bess', title: 'Solar + wind + battery', who: 'Round-the-clock and peak needs', text: 'Hybrid plants with battery storage for steady supply. Compare combinations in the Power Lab before deciding.', icon: 'trend', photo: 'energy-wind-solar', cta: ['/powertrade/power', 'Ask for a hybrid study'] },
  { key: 'site', title: 'Offer your land or roof', who: 'Land and building owners', text: 'Lease land for solar parks or a roof for rooftop projects. Feasibility and title checks come first.', icon: 'map', photo: 'build-excavator', cta: ['/collab', 'Find land & roof programmes'] },
];

/** Get solar / power — the ways a business can get solar power from Unite Solar. */
export default function UniteSolarPower() {
  return (
    <Screen page={{ key: 'unite-solar-power', title: 'Get solar / power', access: 'authenticated' }} header={false}>
      <div className="cz-us">
        <UsHero title={<>Lower your power cost <span>with solar.</span></>} sub="Rooftop EPC, PPA and BOOT, open access, group captive and hybrid storage — choose the model that fits your site and consumption." />
        <div className="cz-us-power">
          {OPTIONS.map((o) => (
            <article key={o.key} className="cz-card cz-us-power-card" data-option={o.key}>
              <img src={photo(o.photo)} alt="" aria-hidden />
              <div className="cz-stack" style={{ gap: 6 }}>
                <h2><Icon name={o.icon} size={20} />{o.title}</h2>
                <small className="cz-muted">{o.who}</small>
                <p>{o.text}</p>
                <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}><ButtonLink size="sm" href={o.cta[0]}>{o.cta[1]} →</ButtonLink>{o.more && <ButtonLink size="sm" variant="secondary" href={o.more[0]}>{o.more[1]}</ButtonLink>}</div>
              </div>
            </article>
          ))}
        </div>
        <Alert tone="info" title="How proposals work">Proposals are prepared from your electricity bills and a site survey. Savings, tariffs and prices are shown only from your own data and the current Unite Solar rate card — every proposal is checked before it is issued. <Link href="/unite-solar/join?role=corporate">Become a corporate partner</Link></Alert>
      </div>
    </Screen>
  );
}
