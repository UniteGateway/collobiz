/**
 * Apple-style building blocks for the public website: a large light hero, a coloured eyebrow, gradient words in a
 * headline and a logo marquee. Server-safe (no hooks). Motion stops under prefers-reduced-motion (CSS).
 */
import React from 'react';

/** Optional background layer (hidden in the Apple style; kept so pages can opt in later). Decorative only. */
export function PmMesh() {
  return (
    <div className="pm-mesh" aria-hidden>
      <i className="pm-blob pm-blob-a" /><i className="pm-blob pm-blob-b" /><i className="pm-blob pm-blob-c" />
      <i className="pm-grid" />
    </div>
  );
}

/** Small rounded label above a headline. */
export function PmEyebrow({ children, tone }: { children: React.ReactNode; tone?: 'green' | 'gold' | 'blue' }) {
  return <p className="pm-eyebrow" data-tone={tone}><i aria-hidden />{children}</p>;
}

/** Gradient text inside a headline. */
export const PmGlow = ({ children }: { children: React.ReactNode }) => <span className="pm-glow">{children}</span>;

/** Large, light page hero used by the inner public pages (deals, Board Rooms, How it works). */
export function PmHero({ eyebrow, tone, title, lead, children, center, soft, id }: {
  eyebrow?: React.ReactNode; tone?: 'green' | 'gold' | 'blue'; title: React.ReactNode; lead?: React.ReactNode; children?: React.ReactNode; center?: boolean; soft?: boolean; id?: string;
}) {
  return (
    <section className={`pm-hero${soft ? ' pm-soft' : ''}${center ? ' is-center' : ''}`} aria-labelledby={id}>
      <div className="pm-wrap pm-hero-in">
        {eyebrow && <PmEyebrow tone={tone}>{eyebrow}</PmEyebrow>}
        <h1 id={id}>{title}</h1>
        {lead && <p className="pm-lede">{lead}</p>}
        {children}
      </div>
    </section>
  );
}

/** Logos that glide sideways. The second copy is hidden from screen readers; motion pauses on hover and stops for reduced motion. */
export function PmMarquee({ items, label }: { items: { key: string; href: string; name: string; logo: string }[]; label: string }) {
  if (!items.length) return null;
  const row = (copy: boolean) => (
    <ul className="pm-marquee-row" aria-hidden={copy || undefined}>
      {items.map((x) => (
        <li key={x.key}><a href={x.href} aria-label={x.name} tabIndex={copy ? -1 : undefined}><img src={x.logo} alt="" loading="lazy" decoding="async" /></a></li>
      ))}
    </ul>
  );
  return <nav className="pm-marquee" aria-label={label}><div className="pm-marquee-track">{row(false)}{row(true)}</div></nav>;
}
