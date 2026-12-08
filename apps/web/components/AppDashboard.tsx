'use client';
/**
 * Dashboards for Unite Apps that work inside COLLABIZ (BIZO, Property sales). Branded with the app's own logo and
 * colours. Every figure comes from the COLLABIZ API for the signed-in business — nothing is estimated or sample data.
 */
import type React from 'react';
import Link from 'next/link';
import { Icon, type IconName } from '@collabiz/ui';
import { inkOn } from '@/components/AppSite';

export function AppDash({ accent, children, app }: { accent: [string, string]; children: React.ReactNode; app: string }) {
  return (
    <div className="adash" data-app-dashboard={app}
      style={{ ['--a1' as string]: accent[0], ['--a2' as string]: accent[1], ['--a1-ink' as string]: inkOn(accent[0]), ['--a2-ink' as string]: inkOn(accent[1]) }}>
      {children}
    </div>
  );
}

export function DashHero({ logos, eyebrow, title, text, actions, image }: { logos: { src: string; alt: string }[]; eyebrow: string; title: string; text: React.ReactNode; actions?: React.ReactNode; image?: string }) {
  return (
    <section className="adash-hero" aria-labelledby="adash-h">
      {image && <img className="adash-hero-img" src={image} alt="" aria-hidden />}
      <div className="adash-hero-in">
        <div className="adash-logos">{logos.map((l) => <span key={l.src}><img src={l.src} alt={l.alt} /></span>)}</div>
        <p className="adash-eyebrow">{eyebrow}</p>
        <h1 id="adash-h">{title}</h1>
        <p className="adash-text">{text}</p>
        {actions && <div className="adash-actions">{actions}</div>}
      </div>
    </section>
  );
}

export interface Stat { label: string; value: React.ReactNode; hint?: React.ReactNode; icon: IconName; tone?: 'brand' | 'good' | 'warn' | 'plain' }

export function DashStats({ items, label }: { items: Stat[]; label: string }) {
  return (
    <ul className="adash-stats" aria-label={label}>
      {items.map((s) => (
        <li key={s.label} data-tone={s.tone ?? 'plain'}>
          <span className="adash-stat-icon"><Icon name={s.icon} size={18} /></span>
          <span className="adash-stat-label">{s.label}</span>
          <strong className="adash-stat-value">{s.value}</strong>
          {s.hint && <span className="adash-stat-hint">{s.hint}</span>}
        </li>
      ))}
    </ul>
  );
}

export interface DashAction { title: string; text: string; icon: IconName; href?: string; external?: boolean; onClick?: () => void; id?: string }

export function DashActions({ items, title }: { items: DashAction[]; title: string }) {
  return (
    <section className="adash-block" aria-labelledby="adash-act">
      <h2 id="adash-act">{title}</h2>
      <ul className="adash-actions-grid">
        {items.map((a) => {
          const inner = <><span className="adash-act-icon"><Icon name={a.icon} size={20} /></span><strong>{a.title}{a.external && <Icon name="external" size={13} />}</strong><span>{a.text}</span></>;
          return (
            <li key={a.title} data-bizo-card={a.id}>
              {a.href ? (a.external ? <a href={a.href} target="_blank" rel="noopener noreferrer">{inner}</a> : <Link href={a.href}>{inner}</Link>)
                : <button type="button" onClick={a.onClick}>{inner}</button>}
            </li>
          );
        })}
      </ul>
    </section>
  );
}

/** A bar showing part of a whole, e.g. units still available. */
export function Meter({ value, total, label }: { value: number; total: number; label: string }) {
  const pct = total > 0 ? Math.round((value / total) * 100) : 0;
  return (
    <span className="adash-meter" role="meter" aria-valuemin={0} aria-valuemax={total} aria-valuenow={value} aria-label={label}>
      <span style={{ width: `${pct}%` }} />
    </span>
  );
}
