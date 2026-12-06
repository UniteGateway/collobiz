import { Text, View } from 'react-native';
import { useRouter } from 'expo-router';
import { UNITE_DIVISIONS } from '@collabiz/types';
import { Notice, Row, ScreenView, Section, s, theme } from '@/components/ui';

/** Unite World (native): the separate space for working with Unite Group, same name and idea as on the web. */
export default function UniteWorld() {
  const router = useRouter();
  const go = (p: string) => () => router.push(p as never);
  return (
    <ScreenView title="Unite World" id="unite-world" subtitle="Work with Unite Group: its businesses, products and solar. Your earnings stay in COLLABIZ.">
      <View testID="unite-world-hero" style={[s.card, { backgroundColor: '#0B4A2C', padding: 16 }]}>
        <Text style={{ color: '#9FF0C2', fontWeight: '700', fontSize: 12, letterSpacing: 0.6 }}>UNITE WORLD</Text>
        <Text style={{ color: '#fff', fontWeight: '700', fontSize: 19, marginTop: 4 }}>One place for everything Unite</Text>
        <Text style={{ color: 'rgba(255,255,255,0.88)', marginTop: 6, lineHeight: 20 }}>Sell Unite products, partner with Unite businesses and go solar with Unite.</Text>
      </View>
      <Section title="Unite Group businesses">
        {UNITE_DIVISIONS.map((d) => (
          <Row key={d.key} icon="business" iconTint={theme.colors.green700} title={d.name} subtitle={d.tagline}
            onPress={go(d.key === 'solar' ? '/unite-solar' : d.key === 'powertek' ? '/powertek' : d.self ? `/ventures/${d.self}` : '/ventures')} testID={`uw-division-${d.key}`} />
        ))}
        <Row icon="apps-outline" iconTint={theme.colors.navy700} title="Unite Apps" subtitle="Innovation apps from Unite Group; unfinished apps show as a microsite" onPress={go('/ventures')} testID="uw-apps-row" />
      </Section>
      <Section title="Sell & partner">
        <Row icon="business" iconTint={theme.colors.green700} title="All Unite businesses" subtitle="Every Unite Group business you can help grow" onPress={go('/ventures')} testID="ventures-row" />
        <Row icon="flash-outline" iconTint={theme.colors.navy700} title="Powertek products" subtitle="Sell any Unite Powertek product and earn commission" onPress={go('/powertek')} testID="powertek-row" />
        <Row icon="library-outline" iconTint={theme.colors.navy700} title="Catalogues & documents" subtitle="Brochures, catalogues, DPRs and datasheets" onPress={go('/library')} testID="library-row" />
      </Section>
      <Section title="Energy">
        <Row icon="sunny-outline" iconTint={theme.colors.green700} title="Unite Solar partnership" subtitle="Franchise / store: sales, stock and earnings" onPress={go('/unite-solar')} testID="unite-solar-row" />
      </Section>
      <Section title="Your earnings">
        <Row icon="wallet" iconTint={theme.colors.green700} title="Earnings" subtitle="Everything you earn, from Unite World and COLLABIZ, in one place" onPress={go('/earnings')} testID="uw-earnings-row" />
      </Section>
      <Notice title="More in Unite World on the web">Selling as a dealer, Industry Club, green power, POWERTRADE, the energy savings calculator, Start a business, Start a venture with AI, new product ideas and Unite Club open in the COLLABIZ web app under Unite World.</Notice>
    </ScreenView>
  );
}
