'use client';
import { useEffect } from 'react';
import { usePathname } from 'next/navigation';

/**
 * Fades [data-reveal] blocks in as they scroll into view. Hidden only once this script runs (html.pm-js), so without
 * JavaScript, or with reduced motion, everything simply shows. Content that loads later is picked up too.
 */
export function PmReveal() {
  const path = usePathname();
  useEffect(() => {
    if (typeof IntersectionObserver === 'undefined' || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const root = document.documentElement;
    const io = new IntersectionObserver((entries) => {
      for (const e of entries) if (e.isIntersecting) { e.target.classList.add('pm-in'); io.unobserve(e.target); }
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
    const scan = () => document.querySelectorAll('[data-reveal]:not(.pm-in)').forEach((el) => {
      const r = el.getBoundingClientRect();
      if (r.top < window.innerHeight && r.bottom > 0) el.classList.add('pm-in'); else io.observe(el);
    });
    scan();
    root.classList.add('pm-js');
    const mo = new MutationObserver(scan);
    mo.observe(document.body, { childList: true, subtree: true });
    return () => { io.disconnect(); mo.disconnect(); };
  }, [path]);
  return null;
}
