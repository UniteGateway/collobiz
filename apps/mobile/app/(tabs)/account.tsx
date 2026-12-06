import { Alert, Text, View } from 'react-native';
import { Redirect, useRouter } from 'expo-router';
import { Loading, Row, ScreenView, Section, s, theme } from '@/components/ui';
import { useSession } from '@/session';

/** Account tab: company, money, work areas and security — every native screen not on the tab bar is reachable from here. */
export default function Account() {
  const { me, loading, signOut } = useSession();
  const router = useRouter();
  if (loading) return <Loading />;
  if (!me) return <Redirect href="/" />;
  const org = me.activeOrg;
  const go = (p: string) => () => router.push(p as never);
  const initials = me.fullName.split(' ').map((p) => p[0]).join('').slice(0, 2).toUpperCase();
  const confirmSignOut = () => Alert.alert('Sign out?', 'You will need your password to sign in again.', [{ text: 'Cancel', style: 'cancel' }, { text: 'Sign out', style: 'destructive', onPress: () => { signOut(); } }]);
  return (
    <ScreenView tab title="Account" id="143-account">
      <View style={[s.card, { flexDirection: 'row', alignItems: 'center', gap: 14, padding: 16 }]}>
        <View style={{ width: 52, height: 52, borderRadius: 26, backgroundColor: theme.colors.navy700, alignItems: 'center', justifyContent: 'center' }}><Text style={{ color: '#fff', fontWeight: '700', fontSize: 18 }}>{initials}</Text></View>
        <View style={{ flex: 1 }}>
          <Text style={[s.h2, { marginBottom: 0 }]}>{me.fullName}</Text>
          <Text style={s.rowSub}>{org ? `${org.name}${org.verificationStatus === 'verified' ? ' · Verified' : ''}` : 'No organization yet'}</Text>
        </View>
      </View>
      {org && (
        <Section title="Company">
          <Row icon="business" title="Partner profile" onPress={go('/profile')} />
          {org.verificationStatus !== 'verified' && <Row icon="checkmark-circle" iconTint={theme.colors.warning} title="Verification status" subtitle="See what’s left to verify" onPress={go('/onboarding/status')} />}
          <Row icon="people" title="Collaboration requests" onPress={go('/collaboration')} />
          <Row icon="alert-circle" title="Disputes" subtitle="Lead, commission, XCHANGE and contract disputes" onPress={go('/disputes')} />
        </Section>
      )}
      {org && (
        <Section title="Performance & learning">
          <Row icon="ribbon" title="Reputation" subtitle="Score, verified record and reviews" onPress={go('/reputation')} />
          <Row icon="trending-up" title="Next membership level" onPress={go('/reputation/excellence')} />
          <Row icon="school" title="Learning & certificates" onPress={go('/learning')} />
          <Row icon="globe" title="Become a country partner" onPress={go('/global/country-partner')} />
        </Section>
      )}
      {/* Same groups and plain names as the web menu: Find work, My deals, Money, Unite, Network. */}
      {org && (
        <Section title="Find work">
          <Row icon="briefcase" iconTint={theme.colors.green700} title="Offers for you" subtitle="Work and products Unite Group sent to you" onPress={go('/offers')} testID="offers-row" />
          <Row icon="shield-checkmark" title="Lead protection" subtitle="Register leads so your introductions are protected" onPress={go('/lead-protection')} />
          <Row icon="bar-chart" title="Sales pipeline" onPress={go('/pipeline')} />
          <Row icon="cash-outline" iconTint={theme.colors.green700} title="Earn by referring" subtitle="COMEARN · refer customers and earn commission" onPress={go('/comearn')} testID="comearn-row" />
        </Section>
      )}
      {org && (
        <Section title="My deals">
          <Row icon="folder-open" title="Projects & site progress" onPress={go('/projects')} />
          <Row icon="people" title="Spare capacity" subtitle="Offices and people free for new work" onPress={go('/capacity')} />
          <Row icon="cube" title="Product enquiries & prices" onPress={go('/trading/enquiry')} />
          <Row icon="time" title="Activity" onPress={go('/activity')} />
        </Section>
      )}
      {org && (
        <Section title="Money">
          <Row icon="wallet" iconTint={theme.colors.green700} title="Earnings" subtitle="Projected, earned and paid commission" onPress={go('/earnings')} />
          <Row icon="card" iconTint={theme.colors.green700} title="Payments received" onPress={go('/payments')} />
          <Row icon="business-outline" iconTint={theme.colors.navy700} title="Invest together" subtitle="Group investments — interest only" onPress={go('/invest')} testID="invest-row" />
        </Section>
      )}
      {org && (
        <Section title="Unite">
          <Row icon="business" iconTint={theme.colors.green700} title="Unite businesses" subtitle="Every Unite Group business you can help grow" onPress={go('/ventures')} testID="ventures-row" />
          <Row icon="sunny-outline" iconTint={theme.colors.green700} title="Unite Solar partnership" subtitle="Franchise / store: sales, stock and earnings" onPress={go('/unite-solar')} testID="unite-solar-row" />
          <Row icon="flash-outline" iconTint={theme.colors.navy700} title="Powertek products" subtitle="Sell any Unite Powertek product and earn commission" onPress={go('/powertek')} testID="powertek-row" />
          <Row icon="library-outline" iconTint={theme.colors.navy700} title="Catalogues & documents" subtitle="Brochures, catalogues, DPRs and datasheets" onPress={go('/library')} testID="library-row" />
        </Section>
      )}
      {org && (
        <Section title="Network">
          <Row icon="people-outline" iconTint={theme.colors.green700} title="Community" subtitle="Members online, thoughts and opportunities" onPress={go('/community')} testID="community-row" />
          <Row icon="calendar" title="Meetings" onPress={go('/meetings')} />
          <Row icon="megaphone" title="Announcements" onPress={go('/announcements')} />
        </Section>
      )}
      <Section title="Settings & help">
        <Row icon="notifications" title="Notifications" onPress={go('/settings/notifications')} />
        <Row icon="lock-closed" title="Sign-in & two-factor" onPress={go('/security')} />
        <Row icon="help-buoy" title="Help & support" onPress={go('/help')} />
        <Row icon="chatbubbles" title="Pilot check-in" subtitle="Two-minute weekly feedback for Unite Group" onPress={go('/pilot')} testID="pilot-row" />
      </Section>
      <Section>
        <Row title="Sign out" icon="log-out-outline" iconTint={theme.colors.danger} chevron={false} onPress={confirmSignOut} testID="sign-out" />
      </Section>
    </ScreenView>
  );
}
