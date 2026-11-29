'use client';
import React, { useEffect } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { ApiError, SCREENS, SCREEN_FAMILIES, type ScreenAccess } from '@collabiz/types';
import { PageHeader, sentenceCase, LoadingState, PermissionDenied, Alert, ButtonLink, ErrorState, EmptyState, UiLink } from '@collabiz/ui';
import { moduleFor } from '@/lib/navigation';
import { useSession, type Me } from '@/lib/session';
import { isForbidden } from '@/lib/hooks';
import { HeroArt, MODULE_EXTRAS, ModuleDocuments } from '@/components/ModuleExtras';
import { MODULE_PHOTO, bannerPhoto, photo } from '@/lib/photos';

/** Client-side gate (UX only — the API enforces every permission server-side). */
export function accessDenial(access: ScreenAccess, me: Me | null): { reason: string; action?: { href: string; label: string } } | null {
  if (access === 'public') return null;
  if (!me) return { reason: 'Please sign in to continue.', action: { href: '/login', label: 'Sign in' } };
  const verified = me.activeOrg?.verificationStatus === 'verified';
  switch (access) {
    case 'authenticated':
      return null;
    case 'partner':
    case 'lead-owner': case 'team-lead': case 'team-member': case 'tender-party': case 'tender-issuer': case 'tender-evaluator':
    case 'project-member': case 'project-lead': case 'thread-member': case 'meeting-member':
      return me.activeOrg ? null : { reason: 'Create your partner account to use this feature.', action: { href: '/onboarding/account-type', label: 'Start onboarding' } };
    case 'verified-partner':
    case 'country-partner':
      if (!me.activeOrg) return { reason: 'Create your partner account first.', action: { href: '/onboarding/account-type', label: 'Start onboarding' } };
      return verified ? null : { reason: 'This action is available to verified partners. Complete KYC/KYB verification to unlock it.', action: { href: '/onboarding/status', label: 'View verification status' } };
    case 'org-owner':
      return me.orgRoles.includes('org_owner') || me.orgRoles.includes('org_admin') ? null : { reason: 'Only organization owners and admins can manage the team.' };
    case 'finance':
      return me.capabilities.includes('commission.approve') ? null : { reason: 'Finance approver role required.' };
    case 'investor':
      return null; // feature-flag + role checks happen server-side
    default:
      return me.platformRoles.length ? null : { reason: 'Unite Group administrator access required.' };
  }
}

/** Development aid only; never enabled in production builds. */
const SHOW_IDS = process.env.NEXT_PUBLIC_SHOW_SCREEN_IDS === 'true';

/** `header={false}` lets a screen render its own hero (it must then provide the page's h1); access gating is unchanged. */
/**
 * Page frame. `id` is a registry screen (001–165). Features added after the registry use `page` instead: a stable key
 * plus its access rule, so the 165 registry IDs stay untouched.
 */
export function Screen({ id, page, children, actions, description, title, eyebrow, header = true }: { id?: string; page?: { key: string; title: string; access: ScreenAccess }; children: React.ReactNode; actions?: React.ReactNode; description?: React.ReactNode; title?: string; eyebrow?: string; header?: boolean }) {
  const def = page ? { id: page.key, title: page.title, access: page.access, family: 0 } : SCREENS.find((s) => s.id === id);
  const { me, loading } = useSession();
  const router = useRouter();
  const path = usePathname();
  const denial = def ? accessDenial(def.access, me) : null;
  useEffect(() => {
    if (!loading && def && def.access !== 'public' && !me) router.replace(`/login?next=${encodeURIComponent(path)}`);
  }, [loading, me, def, router, path]);
  if (!def) return <ErrorState error={`Unknown screen ${id}`} />;
  const sid = def.id;
  const mod = moduleFor(path);
  /** On a module's home page: gradient hero and the module's catalogues & documents. */
  const extras = mod && mod.home === path ? MODULE_EXTRAS[mod.key] : undefined;
  const family = SCREEN_FAMILIES[def.family - 1]?.name;
  return (
    <div data-screen={sid}>
      {header && (() => {
        const shown = title ?? sentenceCase(def.title);
        const head = <PageHeader title={shown} screenId={sid} eyebrow={(() => { const e = eyebrow ?? mod?.label ?? (def.access === 'public' ? undefined : family); return e && e.toLowerCase() === shown.toLowerCase() ? undefined : e; })()} showScreenId={SHOW_IDS} actions={!denial ? actions : undefined} description={description} />;
        const pic = mod ? MODULE_PHOTO[mod.key] : undefined;
        if (extras) return <div className="cz-hero cz-hero-photo" data-palette={extras.palette}>{pic ? <img className="cz-hero-img" src={photo(pic)} alt="" aria-hidden /> : <HeroArt icon={extras.icon} />}{head}</div>;
        // Every other signed-in page gets a compact photo band behind the title (module photo, else by path).
        if (def.access === 'public') return head;
        return <div className="cz-hero cz-hero-photo cz-hero-compact" data-palette={(mod && MODULE_EXTRAS[mod.key]?.palette) ?? 'navy'}><img className="cz-hero-img" src={photo(bannerPhoto(path, mod?.key))} alt="" aria-hidden />{head}</div>;
      })()}
      {mod?.tabs && !mod.ownTabs && mod.tabs.some(([h]) => h === path) && (
        <nav aria-label={`${mod.label} sections`} className="cz-tabs">{mod.tabs.map(([h, l]) => <UiLink key={h} href={h} aria-current={h === path ? 'page' : undefined}>{l}</UiLink>)}</nav>
      )}
      {loading && def.access !== 'public' ? <LoadingState /> : denial ? (
        <div className="cz-card">
          <PermissionDenied reason={denial.reason} />
          {denial.action && <div style={{ textAlign: 'center' }}><ButtonLink href={denial.action.href}>{denial.action.label}</ButtonLink></div>}
        </div>
      ) : <>{children}{extras && me && <div style={{ marginTop: 20 }}><ModuleDocuments moduleKey={extras.docs} /></div>}</>}
    </div>
  );
}

/** Renders API errors with the correct state: 403 → permission denied, otherwise retryable error. */
export function ApiErrorView({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  if (isForbidden(error)) return <PermissionDenied reason={(error as Error).message} />;
  // 409 means "not at this stage yet" (e.g. sealed bids before opening): explain it, don't present it as a failure.
  if (error instanceof ApiError && error.status === 409) return <div className="cz-card"><EmptyState icon="lock" title="Not available at this stage">{error.message}</EmptyState></div>;
  return <ErrorState error={error} onRetry={onRetry} />;
}

export function FormError({ message }: { message: string | null }) {
  return message ? <Alert tone="danger">{message}</Alert> : null;
}
