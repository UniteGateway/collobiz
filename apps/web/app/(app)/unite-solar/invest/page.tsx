'use client';
import { Alert, ButtonLink } from '@collabiz/ui';
import { Screen } from '@/components/Screen';
import { UsHero } from '@/components/UniteSolarSite';

/** Investment & JV — introductions only; any investment follows due diligence and the applicable regulations. */
export default function UniteSolarInvest() {
  return (
    <Screen page={{ key: 'unite-solar-invest', title: 'Investment & JV', access: 'authenticated' }} header={false}>
      <div className="cz-us">
        <UsHero title={<>Invest in <span>solar projects.</span></>} sub="Explore eligible developer joint ventures and project participation with a data room and due-diligence steps." />
        <div className="cz-us-row">
          <section className="cz-card cz-stack" aria-label="Request an invitation"><h2 style={{ margin: 0 }}>Unite Solar investment & JV</h2>
            <p style={{ margin: 0 }}>Investment opportunities are shared by invitation with verified investors and businesses. Request an invitation and Unite Solar will contact you through COLLABIZ.</p>
            <div className="cz-row" style={{ gap: 8, flexWrap: 'wrap' }}><ButtonLink href="/unite-solar/join?role=investor">Request an invitation →</ButtonLink><ButtonLink variant="secondary" href="/invest">Invest together on COLLABIZ</ButtonLink></div>
          </section>
          <section className="cz-card cz-stack" aria-label="Offer land"><h2 style={{ margin: 0 }}>Have land for a solar park?</h2>
            <p style={{ margin: 0 }}>Landowners can explore joint development and leasing. Title and regulatory checks come before any commitment.</p>
            <div><ButtonLink variant="secondary" href="/collab">Find land & roof programmes</ButtonLink></div>
          </section>
        </div>
        <Alert tone="warning" title="Discovery only">COLLABIZ does not sell securities or promise returns. Any investment is made directly between the parties after due diligence, through the channels the law requires.</Alert>
      </div>
    </Screen>
  );
}
