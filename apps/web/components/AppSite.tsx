'use client';
/**
 * Unite Apps: each app's page has its own design, picked from what the app does (software, energy, shopping, media,
 * learning, work, property, community, finance) and filled with that app's own logo, brand colours, photo, features
 * and steps. The product-window and phone pictures are illustrations made from the app's real feature list — they
 * show no figures, prices or user data, and are labelled as illustrations.
 */
import type React from 'react';
import { Icon, type IconName } from '@collabiz/ui';
import type { AppFeature } from '@collabiz/types';

export type AppFamily = 'software' | 'energy' | 'commerce' | 'media' | 'learning' | 'work' | 'property' | 'community' | 'finance';

const FAMILY_OF: Record<AppFamily, string[]> = {
  software: ['bizo', 'leaddna', 'socpost', 'ibrain', 'u-meet', 'digital-seed', 'sunite'],
  energy: ['sunx', 'sungate', 'sunglow', 'green-wallet', 'power-partner', 'solcart'],
  commerce: ['nano-bazar', 'prizo', 'zuppo', '99offers', 'freeticket'],
  media: ['vidplay', '99films', 'moveon-video', 'weekend'],
  learning: ['ai-teacher', 'startsmart'],
  work: ['wakin', 'partimer', 'xpert', 'ev-saathi'],
  property: ['real-bricks', 'prodeal', 'roofz'],
  community: ['goodtime-live', 'help-today', 'withme'],
  finance: ['bestpe', 'powerbank', 'payslip-app', 'unite-digital-bank', 'universal-trade-coin', 'hnw-club', 'ugrow'],
};

export const appFamily = (slug: string): AppFamily | null =>
  (Object.keys(FAMILY_OF) as AppFamily[]).find((f) => FAMILY_OF[f].includes(slug)) ?? null;

/** Section titles in each family's own voice. */
const VOICE: Record<AppFamily, { features: string; plannedFeatures: string; steps: string }> = {
  software: { features: 'Built for the way you work', plannedFeatures: 'On the product roadmap', steps: 'From sign-up to results' },
  energy: { features: 'Cleaner power, made simple', plannedFeatures: 'What is being built', steps: 'How it works' },
  commerce: { features: 'Why shoppers and sellers use it', plannedFeatures: 'Coming to the app', steps: 'Three taps to done' },
  media: { features: 'On the programme', plannedFeatures: 'Coming soon', steps: 'Behind the scenes' },
  learning: { features: 'Learn in a way that suits you', plannedFeatures: 'Planned lessons and tools', steps: 'Your learning path' },
  work: { features: 'Work that fits your life', plannedFeatures: 'Planned for workers and businesses', steps: 'How you get started' },
  property: { features: 'Everything for your next property', plannedFeatures: 'Planned services', steps: 'From search to keys' },
  community: { features: 'People first', plannedFeatures: 'What we are building together', steps: 'How it works' },
  finance: { features: 'Proposed services', plannedFeatures: 'Proposed services', steps: 'How it would work' },
};

export const FEATURE_ICON: Record<string, IconName> = {
  doc: 'documents', globe: 'globe', search: 'search', sparkle: 'sparkles', chart: 'trend', grid: 'grid', shield: 'verify', flag: 'bookmark',
  people: 'users', clock: 'clock', bell: 'bell', check: 'check', map: 'location',
};
const icon = (k: string): IconName => FEATURE_ICON[k] ?? 'check';

/** Readable text colour (#fff or dark) on a brand colour. */
export function inkOn(hex: string): string {
  const h = hex.replace('#', '');
  if (!/^[0-9a-f]{6}$/i.test(h)) return '#ffffff';
  const [r, g, b] = [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16) / 255).map((c) => (c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.45 ? '#111827' : '#ffffff';
}

export interface AppHeroProps {
  family: AppFamily; slug: string; name: string; tagline: string; summary: string; category: string;
  image: string; imageAlt: string; logo?: string; mark: React.ReactNode;
  /** Wide brand artwork with its own lettering: shown as a poster, never under the title. */
  artwork?: string;
  crumb: React.ReactNode; ctas: React.ReactNode; facts: React.ReactNode; note?: React.ReactNode; features: AppFeature[];
}

/** A small, honest picture of the product built from its feature list. */
function ProductWindow({ name, features, logo, mark }: { name: string; features: AppFeature[]; logo?: string; mark: React.ReactNode }) {
  const list = features.slice(0, 6);
  return (
    <figure className="ax-window" aria-label={`Illustration of ${name}`}>
      <div className="ax-window-bar"><i /><i /><i /><span>{name}</span></div>
      <div className="ax-window-body">
        <aside>
          <span className="ax-window-logo">{logo ? <img src={logo} alt="" /> : mark}</span>
          <ul>{list.map((f, i) => <li key={f.title} data-on={i === 0 || undefined}><Icon name={icon(f.icon)} size={14} />{f.title}</li>)}</ul>
        </aside>
        <div className="ax-window-main">
          <strong>{list[0]?.title ?? name}</strong>
          <div className="ax-window-cards">{list.slice(1, 4).map((f) => <div key={f.title}><Icon name={icon(f.icon)} size={16} /><span>{f.title}</span><b /><b /></div>)}</div>
          <div className="ax-window-rows"><b /><b /><b /></div>
        </div>
      </div>
      <figcaption>Illustration</figcaption>
    </figure>
  );
}

function PhoneFrame({ name, image, features, logo, mark }: { name: string; image: string; features: AppFeature[]; logo?: string; mark: React.ReactNode }) {
  return (
    <figure className="ax-phone" aria-label={`Illustration of the ${name} app`}>
      <div className="ax-phone-screen">
        <div className="ax-phone-top"><span className="ax-phone-logo">{logo ? <img src={logo} alt="" /> : mark}</span></div>
        <img className="ax-phone-photo" src={image} alt="" />
        <ul>{features.slice(0, 4).map((f) => <li key={f.title}><span><Icon name={icon(f.icon)} size={15} /></span>{f.title}</li>)}</ul>
      </div>
      <figcaption>Illustration</figcaption>
    </figure>
  );
}

export function AppHero(p: AppHeroProps) {
  const head = (
    <>
      <div className="ax-crumb">{p.crumb}</div>
      <p className="ax-eyebrow"><span className="ax-eyebrow-logo">{p.logo ? <img src={p.logo} alt={`${p.name} logo`} /> : p.mark}</span>{p.category}</p>
      <h1>{p.name}</h1>
      <p className="ax-tag">{p.tagline}</p>
      <p className="ax-lede">{p.summary}</p>
      <div className="ax-ctas">{p.ctas}</div>
    </>
  );
  const tail = <>{p.facts}{p.note}</>;
  const photo = <img className="ax-photo" src={p.image} alt={p.imageAlt} />;
  switch (p.family) {
    case 'software':
      return (
        <section id="overview" className="ax-hero ax-hero-software">
          <div className="ax-in ax-center">{head}{tail}</div>
          <div className="ax-in"><ProductWindow name={p.name} features={p.features} logo={p.logo} mark={p.mark} /></div>
        </section>
      );
    case 'commerce':
      return (
        <section id="overview" className="ax-hero ax-hero-commerce">
          <div className="ax-in ax-split"><div className="ax-text">{head}{tail}</div>
            <div className="ax-media"><span className="ax-blob ax-blob-1" /><span className="ax-blob ax-blob-2" /><PhoneFrame name={p.name} image={p.image} features={p.features} logo={p.logo} mark={p.mark} /></div></div>
        </section>
      );
    case 'media':
    case 'property':
      return (
        <section id="overview" className={`ax-hero ax-hero-${p.family}`}>
          {photo}<span className="ax-shade" aria-hidden />
          <div className="ax-in"><div className="ax-text">{head}{tail}</div>
            {p.artwork && <img className="ax-poster" src={p.artwork} alt={`${p.name} artwork`} />}</div>
        </section>
      );
    case 'finance':
      return (
        <section id="overview" className="ax-hero ax-hero-finance">
          <div className="ax-in ax-split"><div className="ax-text">{head}</div>
            <aside className="ax-ledger"><p className="ax-ledger-h">At a glance</p>{tail}
              <ul>{p.features.slice(0, 4).map((f) => <li key={f.title}><Icon name={icon(f.icon)} size={15} />{f.title}</li>)}</ul></aside></div>
        </section>
      );
    case 'learning':
      return (
        <section id="overview" className="ax-hero ax-hero-learning">
          <div className="ax-in ax-split"><div className="ax-text">{head}{tail}</div>
            <div className="ax-media">{photo}
              <ul className="ax-bubbles" aria-label={`What ${p.name} offers`}>{p.features.slice(0, 3).map((f) => <li key={f.title}>{f.title}</li>)}</ul></div></div>
        </section>
      );
    case 'work':
      return (
        <section id="overview" className="ax-hero ax-hero-work">
          <div className="ax-in ax-split ax-reverse"><div className="ax-text">{head}{tail}</div>
            <div className="ax-media">{photo}
              <div className="ax-card-float"><span className="ax-eyebrow-logo">{p.logo ? <img src={p.logo} alt="" /> : p.mark}</span>
                <ul>{p.features.slice(0, 3).map((f) => <li key={f.title}><Icon name="success" size={15} />{f.title}</li>)}</ul></div></div></div>
        </section>
      );
    case 'community':
      return (
        <section id="overview" className="ax-hero ax-hero-community">
          <div className="ax-in ax-split"><div className="ax-text">{head}{tail}</div>
            <div className="ax-media"><span className="ax-ring" />{photo}<span className="ax-heart"><Icon name="heart" size={22} /></span></div></div>
        </section>
      );
    default: // energy
      return (
        <section id="overview" className="ax-hero ax-hero-energy">
          <div className="ax-in ax-split"><div className="ax-text">{head}{tail}</div>
            <div className="ax-media">{photo}<span className="ax-sun" aria-hidden><Icon name="sun" size={26} /></span></div></div>
          {p.features.length > 0 && <div className="ax-in"><ul className="ax-strip">{p.features.slice(0, 4).map((f) => <li key={f.title}><Icon name={icon(f.icon)} size={18} />{f.title}</li>)}</ul></div>}
        </section>
      );
  }
}

export function AppFeatures({ family, name, features }: { family: AppFamily; name: string; features: AppFeature[] }) {
  if (!features.length) return null;
  const allPlanned = features.every((x) => x.planned);
  const v = VOICE[family];
  return (
    <section id="features" className={`ax-feats-wrap ax-feats-${family}`} aria-labelledby="f-h">
      <div className="ax-in">
        <p className="ax-kicker">{name}</p>
        <h2 id="f-h">{allPlanned ? v.plannedFeatures : v.features}</h2>
        {features.some((x) => x.planned) && <p className="ax-sub">Features marked “Planned” are on the roadmap and not available yet.</p>}
        <ul className="ax-feats">{features.map((x, i) => (
          <li key={x.title}>
            <span className="ax-fnum" aria-hidden>{String(i + 1).padStart(2, '0')}</span>
            <span className="ax-fi"><Icon name={icon(x.icon)} size={20} /></span>
            <strong>{x.title}</strong>{x.text ? <p>{x.text}</p> : null}
            {x.planned && <span className="cz-gp-pill cz-gp-pill-soon">Planned</span>}
            {x.href && <a className="cz-gp-flink" href={x.href} target="_blank" rel="noopener noreferrer">Learn more on {new URL(x.href).host} <Icon name="external" size={13} /></a>}
          </li>
        ))}</ul>
      </div>
    </section>
  );
}

export function AppSteps({ family, steps }: { family: AppFamily; steps: { title: string; text: string }[] }) {
  if (!steps.length) return null;
  return (
    <section className={`ax-steps-wrap ax-steps-${family}`} aria-labelledby="w-h">
      <div className="ax-in">
        <h2 id="w-h">{VOICE[family].steps}</h2>
        <ol className="ax-steps">{steps.map((x, i) => <li key={x.title}><span>{i + 1}</span><strong>{x.title}</strong><p>{x.text}</p></li>)}</ol>
      </div>
    </section>
  );
}
