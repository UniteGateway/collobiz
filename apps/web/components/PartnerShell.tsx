'use client';
import React, { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { AppShell, Icon, UiLink } from '@collabiz/ui';
import { inUniteWorld, partnerNav, UNITE_WORLD_HOME, type Eb5Me } from '@/lib/navigation';
import { useQuery } from '@/lib/hooks';
import { useSession } from '@/lib/session';
import { api } from '@/lib/api';
import { openLiveStream, useLive } from '@/lib/live';
import { GuideChat } from './GuideChat';
import { PageVideos } from './SiteKit';
import { SiteFooter } from './PublicChrome';
import { MegaNav, appMenus } from './MegaMenu';
import { usePersona } from './Persona';
import { AccountMenu, AiAssistant, AppsMenu, NewMenu, TopSearch } from './AppChrome';

const APP_MENUS = appMenus();

export function DemoRibbon() {
  const f = useQuery<{ demoMode?: boolean }>('/meta/features');
  if (!f.data?.demoMode) return null;
  return <div className="cz-demo-ribbon" role="note"><strong>Demonstration environment</strong> · Companies, people and figures shown are sample data for evaluation.</div>;
}

export function PartnerShell({ children }: { children: React.ReactNode }) {
  const path = usePathname();
  const { me, logout, switchOrg } = useSession();
  const alerts = useQuery<{ unread: number }>(me ? '/notifications' : null, { unread: 'true' });
  const eb5 = useQuery<Eb5Me>(me ? '/eb5/me' : null);
  const persona = usePersona(!!me);
  const initials = me?.fullName.split(/\s+/).map((p) => p[0]).slice(0, 2).join('').toUpperCase();
  const unread = alerts.data?.unread ?? 0;
  // Presence for the Community "online now" list: a heartbeat each minute while the app is open and visible.
  useEffect(() => {
    if (!me) return;
    const beat = () => { if (document.visibilityState === 'visible') api.post('/community/heartbeat').catch(() => undefined); };
    beat();
    const t = setInterval(beat, 60_000);
    return () => clearInterval(t);
  }, [me]);
  // Live updates: one stream per tab; a new notification refreshes the bell at once and shows a short toast.
  useEffect(() => (me ? openLiveStream() : undefined), [me]);
  const [toast, setToast] = useState<{ title: string; link: string | null } | null>(null);
  useLive((e) => {
    if (e.type !== 'notification') return;
    alerts.reload();
    setToast({ title: e.data.title, link: e.data.link });
    window.setTimeout(() => setToast(null), 6000);
  });
  const unite = !!me?.activeOrg && inUniteWorld(path);
  const tools = me ? (
    <>
      <AiAssistant />
      <UiLink href="/search" className="cz-icon-btn cz-search-mobile" aria-label="Search"><Icon name="search" /></UiLink>
      <UiLink href="/notifications" className="cz-icon-btn" aria-label={unread ? `${unread} unread notifications` : 'Notifications'}><Icon name="bell" />{unread > 0 && <span className="cz-dot">{unread > 99 ? '99+' : unread}</span>}</UiLink>
      <AppsMenu />
    </>
  ) : null;
  const menu = me ? <AccountMenu me={me} logout={logout} switchOrg={switchOrg} /> : null;
  return (
    <AppShell sections={partnerNav(me, {}, eb5.data, persona.data?.persona, path)} world={unite ? 'unite' : undefined} currentPath={path} product="Partner" tools={tools} userMenu={menu} banner={<DemoRibbon />} subbar={me ? <div className="cz-mm-bar"><MegaNav menus={APP_MENUS} label="Explore" /></div> : undefined}
      search={me ? <TopSearch /> : undefined} sidebarHeader={me ? <NewMenu /> : undefined} railable
      sidebarFooter={me ? <><div className="cz-sidebar-user"><span className="cz-avatar" aria-hidden>{initials}</span><span><strong>{me.fullName}</strong><span>{me.activeOrg?.name ?? 'No organization yet'}</span></span></div><button type="button" className="cz-sidebar-signout" onClick={logout}><Icon name="logout" size={16} />Sign out</button></> : undefined}>
      {unite && (
        <div className="cz-world-bar" data-testid="unite-world-bar" role="note">
          <UiLink href={UNITE_WORLD_HOME} className="cz-world-name"><Icon name="globe" size={16} />Unite World</UiLink>
          <span className="cz-world-sub">Working with Unite Group · your earnings stay in COLLABIZ</span>
          <UiLink href="/dashboard" className="cz-world-back"><Icon name="prev" size={14} />Back to COLLABIZ</UiLink>
        </div>
      )}
      {children}
      <PageVideos app heading="Videos" />
      <GuideChat />
      <div className="cz-toast-wrap" aria-live="polite">{toast && <UiLink href={toast.link ?? '/notifications'} className="cz-toast" onClick={() => setToast(null)}><Icon name="bell" size={16} />{toast.title}</UiLink>}</div>
      <div className="cz-app-bigfoot"><SiteFooter /></div>
    </AppShell>
  );
}
