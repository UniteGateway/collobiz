import type { Metadata } from 'next';
import Link from 'next/link';
import { Icon } from '@collabiz/ui';
import { PlatformGrid } from '@/components/PlatformGrid';
import { PmEyebrow, PmGlow, PmHero, PmMesh } from '@/components/Premium';
export const metadata: Metadata = { title: 'How Collaboration Works' };

const LIFECYCLE = ['Draft', 'Submitted', 'Consent check', 'Duplicate review', 'Verified', 'Unite priority review', 'Accepted / Released', 'Qualification', 'Proposal', 'Award', 'Execution', 'Milestone certification', 'Settlement', 'Closed'];

const ROUTES: { key: string; photo: string; title: string; text: string }[] = [
  { key: 'A', photo: 'industry-engineer', title: 'Unite-owned business', text: 'A Unite Group company publishes a product, job, RFQ, project or distributor request. Qualified partners apply; Unite controls commercial approvals and signing.' },
  { key: 'B', photo: 'person-laptop', title: 'Partner-originated opportunity', text: 'You submit a client-approved requirement. The matching Unite Group company gets a timed first review (default 4 business hours, configurable) and you receive a verified tracking ID and protection certificate.' },
  { key: 'C', photo: 'trade-warehouse-team', title: 'Partner exchange', text: 'If Unite declines or releases the opportunity — and the buyer consented — eligible partners can bid. Contracting principals and platform fees are disclosed.' },
  { key: 'D', photo: 'build-site-team', title: 'Joint execution', text: 'When more capability is needed, form a multi-partner team with NDA, role allocation, commercial sharing proposal, approvals and execution milestones.' },
];

const RULES = [
  'No release of personally identifying buyer details without sufficient authorization.',
  'Duplicate leads are decided on evidence, timestamps and relationship history — not first-click ownership.',
  'Urgent tenders, holidays and customer-restricted leads follow exception workflows.',
  'Escalation to the category owner and central operations before auto-release where consent and rules allow.',
  'A partner can never approve their own KYC, deal award or commission payout.',
];

/** Screen 003 — How Collaboration Works (Master Book §2.1–2.3). */
export default function HowItWorksPage() {
  return (
    <div className="pm" data-screen="003">
      <PmHero eyebrow="How it works" tone="blue" id="how-h1" center title={<>How <PmGlow>collaboration</PmGlow> works</>}
        lead="From verified registration to settled commission, every step is recorded with identity, consent, timestamps and approvals.">
        <div className="pm-ctas" style={{ justifyContent: 'center' }}>
          <Link href="/start" className="pm-btn pm-btn-glow">Get started<Icon name="arrow" size={17} /></Link>
          <Link href="/opportunities/public" className="pm-btn pm-btn-glass">See opportunities</Link>
        </div>
        <ul className="pm-hero-facts" style={{ justifyContent: 'center' }} aria-label="In short">
          <li><Icon name="teams" size={15} />4 ways to work together</li><li><Icon name="check" size={15} />14 recorded lifecycle steps</li><li><Icon name="user" size={15} />1 account for everything</li>
        </ul>
      </PmHero>

      <section className="pm-section pm-light" aria-labelledby="routes-h">
        <div className="pm-wrap">
          <div className="pm-head" data-reveal><div><PmEyebrow tone="green">The Unite-first hybrid model</PmEyebrow><h2 id="routes-h">Four ways to work together.</h2>
            <p className="pm-sub">Whoever brings the opportunity, the rules are the same and every step is on record.</p></div></div>
          <ul className="pm-routes">
            {ROUTES.map((r) => (
              <li key={r.key} data-reveal>
                <div className="pm-routes-img"><img src={`/photos/${r.photo}.webp`} alt="" loading="lazy" decoding="async" /><span>{r.key}</span></div>
                <div className="pm-routes-body"><h3>{r.title}</h3><p>{r.text}</p></div>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <section className="pm-section pm-dark" aria-labelledby="life-h">
        <PmMesh />
        <div className="pm-wrap">
          <div className="pm-head" data-reveal><div><PmEyebrow tone="blue">Opportunity lifecycle</PmEyebrow><h2 id="life-h">Fourteen steps. <PmGlow>All on record.</PmGlow></h2></div></div>
          <ol className="pm-life" data-reveal>{LIFECYCLE.map((s, i) => <li key={s}><span>{String(i + 1).padStart(2, '0')}</span>{s}</li>)}</ol>
        </div>
      </section>

      <section className="pm-section pm-soft" aria-labelledby="rules-h">
        <div className="pm-wrap pm-rules">
          <div className="pm-rules-img" data-reveal><img src="/photos/team-handshake.webp" alt="" loading="lazy" decoding="async" /></div>
          <div data-reveal>
            <PmEyebrow tone="green">Fair routing</PmEyebrow>
            <h2 id="rules-h">Fair routing rules.</h2>
            <ul className="pm-checks">{RULES.map((r) => <li key={r}><span><Icon name="check" size={14} /></span>{r}</li>)}</ul>
          </div>
        </div>
      </section>

      <section className="pm-section pm-light" aria-labelledby="platform-h">
        <div className="pm-wrap cz-hx">
          <div className="pm-head" data-reveal><div><PmEyebrow tone="blue">The platform</PmEyebrow><h2 id="platform-h">Everything in COLLABIZ.</h2>
            <p className="pm-sub">Every capability works with the others — the same customer, team and ledger from first call to final payment.</p></div></div>
          <PlatformGrid />
        </div>
      </section>

      <section className="pm-section pm-light pm-last" aria-labelledby="cta-h">
        <div className="pm-wrap">
          <div className="pm-cta pm-dark" data-reveal>
            <PmMesh />
            <h2 id="cta-h">Ready to <PmGlow>collaborate?</PmGlow></h2>
            <p>Create your free account and register your first opportunity today.</p>
            <div className="pm-ctas"><Link href="/signup" className="pm-btn pm-btn-glow">Create a free account<Icon name="arrow" size={17} /></Link></div>
          </div>
        </div>
      </section>
    </div>
  );
}
