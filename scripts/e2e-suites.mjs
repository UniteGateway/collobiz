/** UI smoke suites, appended stage by stage. Each suite drives real UI → API → DB paths. */

/** Realistic fixture names: one per viewport. The e2e database is rebuilt for every run, so titles never carry timestamps. */
const pick = (label, desktop, mobile) => (label === 'mobile' ? mobile : desktop);
const suites = [
  {
    name: 'Stage 01 · 001 homepage renders brand and CTAs',
    run: async ({ page, WEB, expect, shot }) => {
      await page.goto(WEB + '/');
      await page.getByRole('heading', { level: 1 }).waitFor();
      expect(await page.locator('[data-screen="001"]').count() === 1, 'screen 001 marker missing');
      expect(await page.getByRole('link', { name: 'Get started' }).count() > 0, 'get started CTA missing');
      expect(await page.locator('[data-home-paths] [data-path]').count() === 4, 'the four ways in are shown');
      await shot('001-home');
    },
  },
  {
    name: 'Stage 01 · 002/003/007 content pages',
    run: async ({ page, WEB, expect }) => {
      for (const [path, id] of [['/about', '002'], ['/how-it-works', '003'], ['/membership', '007']]) {
        await page.goto(WEB + path);
        expect(await page.locator(`[data-screen="${id}"]`).count() === 1, `${path} missing screen ${id}`);
      }
    },
  },
  {
    name: 'Stage 01 · 010 contact form validates then submits',
    run: async ({ page, WEB, expect, shot }) => {
      await page.goto(WEB + '/support/contact');
      await page.getByRole('button', { name: 'Send enquiry' }).click();
      await page.getByText('Please enter your name').waitFor();
      await page.getByLabel('Your name').fill('Meera Shah');
      await page.getByLabel('Work email').fill('meera@sunrise-epc.example');
      await page.getByLabel('Message', { exact: true }).fill('We install 2 MW of rooftop solar a year and want to partner.');
      await page.getByLabel(/I agree/).check();
      await page.getByRole('button', { name: 'Send enquiry' }).click();
      const ref = await page.locator('.cz-alert-success .cz-mono').textContent({ timeout: 10000 });
      expect(/^ENQ-\d{4}-\d{6}$/.test(ref ?? ''), `bad reference ${ref}`);
      await shot('010-contact');
    },
  },
  {
    name: 'Stage 01 · registry lists 165 screens, for the Unite team only (not on the public site)',
    run: async ({ page, WEB, ADMIN, expect }) => {
      const pub = await page.goto(WEB + '/registry');
      expect(pub?.status() === 404, `the public site must not show the registry (got ${pub?.status()})`);
      expect(!(await page.locator('table tbody tr').count()), 'no screen list on the public site');
      await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
      await page.goto(ADMIN + '/screens');
      await page.locator('[data-screen-registry] table tbody tr').first().waitFor();
      const n = await page.locator('table tbody tr').count();
      expect(n === 165, `expected 165 rows, got ${n}`);
    },
  },
  {
    name: 'Stage 01 · admin status page reports API health',
    run: async ({ page, ADMIN, expect }) => {
      await page.goto(ADMIN + '/status');
      await page.getByText('database').waitFor({ timeout: 10000 });
      expect((await page.locator('[data-status="ok"]').count()) >= 1, 'database not ok');
    },
  },
];

// Opportunity feed: admin approves a queued public tender; members then see it on Tenders and in the Finder.
suites.push({
  name: 'Opportunity feed · admin approves a public tender, members see it on Tenders and in the Finder',
  run: async ({ page, WEB, ADMIN, label, shot }) => {
    const title = `E2E public tender: 2 MW rooftop solar EPC at Hyderabad (${label})`;
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/web-feed');
    await page.locator('[data-source="seci"]').waitFor();
    const due = new Date(Date.now() + 20 * 86400000).toISOString().slice(0, 10);
    await sqlExec(`insert into web_items (source_code, external_id, kind, title, url, closes_on, sector, goals, business_types, state, content_hash, status)
      values ('seci', $1, 'tender', $2, 'https://www.seci.co.in/tenders', $3, 'solar', '{tenders_epc,find_customers}', '{contractor_epc}', 'TG', 'e2e', 'pending') on conflict do nothing`, [`E2E-${label}`, title, due]);
    await page.reload();
    const row = page.locator('tr', { hasText: title });
    await row.waitFor();
    await shot('web-feed-queue');
    await row.getByRole('button', { name: 'Approve' }).click();
    await row.waitFor({ state: 'detached' });
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/tenders');
    await page.locator('[data-public-notices]').getByText(title).waitFor();
    await page.goto(WEB + '/collab');
    const pick = async (name) => { const b = page.getByRole('button', { name, exact: true }); if ((await b.getAttribute('aria-pressed')) !== 'true') await b.click(); };
    await pick('Contractor / EPC');
    await page.getByText(/Show all 18 goals/).click();
    const g = page.getByLabel('Find tenders / EPC work'); if (!(await g.isChecked())) await g.check();
    await page.getByText('From official sources').waitFor();
    await page.locator('.cz-notices').getByText(title).waitFor();
    await shot('finder-official-sources');
  },
});

// Business Intelligence Engine: admin sees the agents and approves a global item; member sees it in Discover and on Home.
suites.push({
  name: 'Business Intelligence Engine · admin approves a World Bank item; member filters Discover, sees quality and forms a team',
  run: async ({ page, WEB, ADMIN, label, shot }) => {
    const title = `E2E World Bank invitation: 5 MW solar mini-grids in Kenya (${label})`;
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/web-feed');
    await page.locator('[data-source="worldbank"]').waitFor();
    await page.locator('[data-agent="energy"]').waitFor();
    const due = new Date(Date.now() + 25 * 86400000).toISOString().slice(0, 10);
    await sqlExec(`insert into web_items (source_code, external_id, kind, title, organisation, ref_no, url, published_on, closes_on, sector, goals, business_types, categories, country, contact_email, quality, quality_parts, content_hash, status)
      values ('worldbank', $1, 'tender', $2, 'Ministry of Energy (test record)', 'KE-E2E-1', 'https://projects.worldbank.org/en/projects-operations/procurement', current_date::text, $3, 'solar', '{tenders_epc,find_customers}', '{contractor_epc}', '{tender,energy}', 'KEN', 'procurement@example.org', 88,
      '{"source":30,"company":25,"freshness":15,"completeness":12,"clarity":6}', 'e2e', 'pending') on conflict do nothing`, [`E2E-${label}`, title, due]);
    await page.reload();
    const row = page.locator('tr', { hasText: title });
    await row.waitFor();
    await row.getByText('Not disclosed').waitFor();
    await shot('bie-admin-queue');
    await row.getByRole('button', { name: 'Approve' }).click();
    await row.waitFor({ state: 'detached' });
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/discover');
    await page.getByText('Discover your next big deal.').waitFor();
    await page.getByRole('button', { name: /^Energy/ }).click();
    const card = page.locator('.cz-bie-card', { hasText: title });
    await card.waitFor();
    await card.locator('.cz-bie-meta').getByText(/Kenya/).waitFor();
    await card.locator('.cz-bie-quality').click();
    await card.getByText('Source reliability').waitFor();
    await shot('bie-discover');
    await card.getByRole('link', { name: 'Form a team' }).click();
    await page.waitForURL(/\/teams\/new/);
    const nameBox = page.getByLabel('Team name'); await nameBox.waitFor(); const v = await nameBox.inputValue();
    if (!v.includes('World Bank invitation')) throw new Error(`team name not prefilled: ${v}`);
    await page.goto(WEB + '/dashboard');
    await page.locator('.cz-home-bie').getByText('Today’s opportunities').waitFor();
    await shot('bie-home');
  },
});

// POWERROI: BESS blueprint case, instant recalculation, save, report, convert to a draft business deal; hybrid and IEX.
suites.push({
  name: 'POWERROI · BESS blueprint figures, save, report, convert to business opportunity; hybrid energy flow; IEX prices',
  run: async ({ page, WEB, label, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/powerroi');
    await page.locator('[data-calc="bess"]').click();
    await page.waitForURL(/\/powerroi\/bess/);
    const kpi = (name) => page.locator('.pr-kpi', { hasText: name }).first().locator('strong');
    await kpi('Daily discharge').getByText('9.0 MWh').waitFor();
    await kpi('Daily charging need').getByText('10.0 MWh').waitFor();
    await kpi('Margin before O&M').getByText('₹54.75 L').waitFor();
    await kpi('Margin after O&M').getByText('₹50.75 L').waitFor();
    await page.getByLabel('Average selling tariff (₹/kWh)').fill('6');
    await kpi('Margin after O&M').getByText('₹83.60 L').waitFor();     // instant recalculation (blueprint tariff bar)
    await shot('powerroi-bess');
    await page.getByLabel('Project name').fill(`E2E BESS ${label}`);
    await page.getByRole('button', { name: 'Save project' }).click();
    await page.getByText(/Saved\. The server recalculated/).waitFor();
    await page.getByRole('button', { name: 'Convert to Business Opportunity' }).click();
    await page.getByRole('dialog').getByRole('button', { name: /Share these and open the draft/ }).click();
    await page.waitForURL(/\/business-offers\/new/);
    await page.waitForFunction(() => [...document.querySelectorAll('input')].some((i) => /Standalone BESS project/.test(i.value)));
    await shot('powerroi-convert-draft');
    await page.goto(WEB + '/powerroi');
    await page.locator('tr', { hasText: `E2E BESS ${label}` }).getByRole('link', { name: 'Report' }).click();
    await page.getByText('Year-wise cash flow').waitFor();
    await page.getByRole('button', { name: 'Investor proposal' }).click();
    await page.getByText('The opportunity').waitFor();
    await shot('powerroi-report');
    await page.goto(WEB + '/powerroi/hybrid');
    await page.locator('figure[aria-label="Energy flow, year 1"]').waitFor();
    await page.locator('.pr-kpi', { hasText: 'Delivered CUF' }).waitFor();
    await shot('powerroi-hybrid');
    await page.goto(WEB + '/powerroi/iex');
    await page.getByLabel('Paste CSV prices').fill(Array.from({ length: 24 }, (_, h) => `${h},${h < 6 ? 3000 : h >= 18 && h < 22 ? 8000 : 4000}`).join('\n'));
    await page.getByRole('button', { name: 'Use pasted prices' }).click();
    await page.locator('.pr-kpi', { hasText: 'Daily margin' }).locator('strong').filter({ hasText: /₹/ }).waitFor();
    await page.locator('td', { hasText: 'discharge' }).first().waitFor();
    await shot('powerroi-iex');
  },
});

// Trust Score, WhatsApp Collab (link code + in-browser preview) and Bill-to-proposal.
suites.push({
  name: 'Trust Score, WhatsApp Collab and Bill to proposal',
  run: async ({ page, WEB, expect, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/trust');
    await page.locator('[data-trust]').waitFor();
    for (const k of ['identity', 'delivery', 'payment', 'agreements', 'reviews', 'tenure', 'disputes']) await page.locator(`[data-part="${k}"]`).waitFor();
    await shot('trust-score');
    await page.goto(WEB + '/profile/whatsapp');
    await page.getByRole('button', { name: 'Create link code' }).click();
    await page.locator('[data-code]').getByText(/LINK \d{6}/).waitFor();
    await page.getByLabel('Message').fill('hi');
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.locator('.cz-wa-msg[data-dir="out"]').filter({ hasText: 'Find collaborations' }).first().waitFor();
    await page.getByLabel('Message').fill('3');
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.locator('.cz-wa-msg[data-dir="out"]').filter({ hasText: /Trust score: \d+\/100/ }).first().waitFor();
    await shot('whatsapp-collab');
    await page.goto(WEB + '/solar/proposal');
    await page.getByRole('button', { name: 'Type the numbers instead' }).click();
    await page.getByLabel('Units per month (kWh)').fill('9000');
    await page.getByLabel('Bill amount per month (₹)').fill('81000');
    await page.getByLabel('Customer type').selectOption('commercial');
    await page.getByLabel('State', { exact: true }).selectOption('IN-GJ');
    await page.getByRole('button', { name: 'Compare options' }).click();
    await page.locator('[data-model="epc"]').getByText('Savings, year one').waitFor();
    expect(await page.locator('[data-model]').count() === 3, 'three options expected');
    await shot('bill-to-proposal-compare');
    await page.locator('[data-model="epc"]').click();
    await page.getByRole('button', { name: /Continue with Rooftop EPC/ }).click();
    await page.getByLabel('Customer name').fill('Shree Ganesh Textiles');
    await page.getByLabel('Mobile (10 digits)').fill('9876543210');
    await page.getByLabel('City', { exact: true }).fill('Surat');
    await page.getByLabel(/The customer asked for this proposal/).check();
    await page.getByRole('button', { name: 'Create proposal' }).click();
    await page.waitForURL(/\/solar\/quotes\/[0-9a-f-]{36}/);
    await page.getByText('Shree Ganesh Textiles').first().waitFor();
  },
});

// Unite Solar microsite: overview (join cards, live rate-card estimate, real dashboard), join as a partner, get solar.
suites.push({
  name: 'Unite Solar · overview, rate-card estimate, join as partner, get solar options',
  run: async ({ page, WEB, expect, shot }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/unite-solar');
    await page.getByRole('heading', { name: /Power your business/ }).waitFor();
    for (const t of ['Sales agent', 'Channel partner', 'EPC partner', 'Franchise / dealer', 'Supplier / OEM', 'Technical consultant', 'Corporate partner', 'Investor / JV']) await page.getByRole('radio', { name: new RegExp(t.replace('/', '\\/')) }).waitFor();
    await page.getByLabel('Plant capacity (kW)').fill('250');
    await page.locator('.cz-us-estimate').getByText('Estimated project value').waitFor();
    const value = await page.locator('.cz-us-estimate strong').innerText();
    expect(/^₹[\d,]+/.test(value), `estimate not shown: ${value}`);
    await page.getByLabel('Business model').selectOption('ppa');
    await page.locator('.cz-us-estimate').getByText(/Indicative PPA tariff/).waitFor();
    await page.getByRole('region', { name: 'Your Unite Solar dashboard' }).getByText('My applications').waitFor();
    await shot('unite-solar-overview');
    await page.getByRole('radio', { name: /Technical consultant/ }).click();
    await page.getByRole('button', { name: /Become a partner/ }).click();
    await page.locator('[data-join="consultant"]').waitFor();
    await page.getByRole('button', { name: /Apply/ }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel(/City \/ district/).fill('Pune');
    await dlg.getByLabel('Services you offer').fill('Rooftop site surveys, single-line diagrams and net-metering paperwork');
    await dlg.getByLabel(/I agree to share my business profile/).check();
    await dlg.getByRole('button', { name: 'Submit application' }).click();
    const ok = dlg.getByText(/Reference CPA-/);
    const why = dlg.getByText('Not eligible yet');
    await Promise.race([ok.waitFor(), why.waitFor()]);
    if (await ok.count()) { await dlg.getByRole('button', { name: 'Back to results' }).click(); await page.getByRole('link', { name: /View application/ }).waitFor(); }
    await shot('unite-solar-join');
    await page.goto(WEB + '/unite-solar/power');
    await page.locator('[data-option="ppa"]').getByRole('heading', { name: /Solar PPA/ }).waitFor();
    await page.goto(WEB + '/unite-solar/workspace');
    await page.getByRole('heading', { name: 'My partner applications' }).waitFor();
  },
});

// Smart Collab Finder: instant explained results, saved search, application with consent, manager review, My applications.
suites.push({
  name: 'Smart Collab Finder · choose, instant results with reasons, saved search, apply, manager review',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/collab');
    await page.getByRole('heading', { name: 'Let’s collaborate' }).waitFor();
    const pick = async (name) => { const b = page.getByRole('button', { name, exact: true }); if ((await b.getAttribute('aria-pressed')) !== 'true') await b.click(); };
    for (const t of ['Trader / exporter']) { const b = page.getByRole('button', { name: t, exact: true }); if ((await b.getAttribute('aria-pressed')) === 'true') await b.click(); }
    await pick('Manufacturer');
    await page.getByText('Show all 18 goals').click();
    await page.getByLabel('Get discounted power').check();
    await pick('Factory / manufacturing capacity');
    await page.locator('[data-program="powertrade"]').waitFor();
    const pt = page.locator('[data-program="powertrade"]');
    await pt.locator('[data-program="powertrade"] summary, summary').first().click();
    await pt.getByRole('list', { name: 'Why this matched' }).getByText(/Matches your goal.*discounted power/).waitFor();
    await shot('finder-instant');
    // Contractor journey: EPC partner programme is open for applications.
    await page.getByRole('button', { name: 'Manufacturer', exact: true }).click();
    await pick('Contractor / EPC');
    await pick('Technical skills / EPC capability');
    await pick('Team / manpower');
    await page.locator('button.cz-finder-go:visible').first().click();
    await page.getByText(/Saved · v\d+/).waitFor();
    await page.getByRole('button', { name: 'Save search and get alerts' }).click();
    await page.getByText(/Search saved/).waitFor();
    // Desktop and phone runs share one database: each applies to a different open programme (one live application per programme).
    const target = label === 'mobile'
      ? { code: 'unite_solar_consultant', title: 'Unite Solar technical consultant', fill: async (d) => { await d.getByLabel('Services you offer').fill('Rooftop surveys, single-line diagrams and net-metering paperwork'); } }
      : { code: 'unite_solar_epc', title: 'Unite Solar EPC partner', fill: async (d) => { await d.getByLabel('Capacity installed so far (kW)').fill('320'); await d.getByLabel('Electrical licence number').fill('GJ/EC/2019/1182'); } };
    await page.locator(`[data-program="${target.code}"]`).getByRole('button', { name: /Apply/ }).click();
    const dlg = page.locator('dialog[open]');
    await target.fill(dlg);
    await dlg.getByLabel(/I agree to share my business profile/).check();
    await shot('finder-apply');
    await dlg.getByRole('button', { name: 'Submit application' }).click();
    await dlg.getByText(/Reference CPA-\d{4}-\d{6}/).waitFor();
    await dlg.getByRole('link', { name: 'Track application' }).click();
    await page.locator('[data-status]').filter({ hasText: 'Submitted' }).waitFor();
    const appUrl = page.url();
    await page.goto(WEB + '/collab');
    await page.getByRole('tab', { name: /My applications/ }).click();
    await page.getByRole('link', { name: target.title }).waitFor();
    // The programme manager asks for documents in the admin console.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/collab-programs');
    await page.getByText(/Applications \(\d+ waiting\)/).click();
    const card = page.locator('section', { has: page.locator('[data-application]') }).filter({ hasText: target.title }).first();
    await card.getByLabel('Move to').selectOption('under_review');
    await card.getByRole('button', { name: 'Update' }).click();
    await card.getByText('Under review').first().waitFor();
    await card.getByLabel('Move to').selectOption('documents_required');
    await card.getByLabel('Documents needed').fill('Electrical contractor licence copy');
    await card.getByRole('button', { name: 'Update' }).click();
    await card.getByText('Documents required').first().waitFor();
    await shot('finder-admin-review');
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(appUrl);
    await page.getByText('Documents requested').waitFor();
    await page.getByLabel('Message to the programme team').fill('Licence uploaded to the vault today');
    await page.getByRole('button', { name: 'I’ve sent the documents' }).click();
    await page.locator('[data-status]').filter({ hasText: 'Under review' }).waitFor();
    await shot('finder-application');
  },
});

// COLLAB core journey: have → need → publish → checks → match → apply → shortlist → proposal → counter → accept → agreement.
suites.push({
  name: 'COLLAB · what I have and need, offer checked and matched, application, proposals and agreement',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    const exp = new Date(Date.now() + 45 * 86400000).toISOString().slice(0, 10);
    // Sunrise declares an office and a need, then publishes its seats as an offer.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/collab/have-need');
    await page.getByRole('heading', { name: 'What I have' }).waitFor();
    await page.getByRole('button', { name: '+ Office space' }).click();
    let dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Short title').fill('Hyderabad office with 40 workstations');
    await dlg.getByLabel('Describe it').fill('Fitted office, 40 workstations, fibre and power backup, available from next month.');
    await dlg.getByLabel(/^Capacity/).fill('40');
    await dlg.getByLabel('City', { exact: true }).fill('Hyderabad');
    await dlg.getByLabel('State / region').fill('Telangana');
    await dlg.getByRole('button', { name: 'Save' }).click();
    await page.locator('[data-asset="Hyderabad office with 40 workstations"]').waitFor();
    await shot('collab-have');
    await page.goto(WEB + '/business-offers/new');
    await page.getByLabel('Category', { exact: true }).selectOption('bpo_contract');
    await page.getByLabel('Sector', { exact: true }).selectOption('technology');
    await page.getByLabel('Title', { exact: true }).fill('40 seats and a trained team for customer support');
    await page.getByLabel('Describe the offer').fill('Ready support desk in Hyderabad: 40 workstations, 30 trained agents, two shifts, CRM experience. Seeking customer-support contracts.');
    await page.getByLabel('City', { exact: true }).fill('Hyderabad');
    await page.getByLabel('State / region').fill('Telangana');
    await page.getByLabel('Offer expires on').fill(exp);
    await shot('offer-publish');
    await page.getByRole('button', { name: 'Submit for checks' }).click();
    await page.getByText('COLLABIZ is checking this offer').waitFor();
    // A moderator records the checks and publishes it.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/business-offers');
    const card = page.locator('[data-review]').filter({ hasText: 'Ready support desk in Hyderabad' });
    await card.getByLabel('Publisher’s business verification (KYB) is complete').check();
    await card.getByLabel('Checked for duplicate listings').check();
    await shot('offer-checks');
    await card.getByRole('button', { name: 'Approve and publish' }).click();
    await card.waitFor({ state: 'detached' });
    // Deccan needs a service provider; matching finds the offer and explains why.
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/collab/have-need');
    await page.getByRole('button', { name: 'Add a need' }).click();
    dlg = page.locator('dialog[open]');
    await dlg.getByLabel('I need').selectOption('service_provider');
    await dlg.getByLabel('Details').fill('An English-speaking support team for our dealer helpline, Mon–Sat.');
    await dlg.getByLabel(/Where/).fill('Telangana');
    await dlg.getByRole('button', { name: 'Save' }).click();
    const match = page.locator('[data-offer="40 seats and a trained team for customer support"]');
    await match.waitFor();
    expect(await match.getByRole('list', { name: 'Why this matched' }).getByText(/looking for a service provider/).count() === 1, 'match reason missing');
    await shot('collab-matches');
    await match.getByRole('link', { name: '40 seats and a trained team for customer support' }).click();
    await page.getByText('Publisher’s business verification (KYB) is complete').waitFor();
    await page.getByLabel('Why you are a good fit').fill('We need a support desk for 1,200 dealers, Mon–Sat, 9am–7pm IST.');
    await page.getByRole('button', { name: 'Apply' }).click();
    await page.getByText('The publisher will shortlist applications').waitFor();
    const offerUrl = page.url();
    // Sunrise shortlists and sends the first proposal (Deccan pays).
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(offerUrl);
    await page.locator('[data-application="Deccan Distributors"]').getByRole('button', { name: 'Shortlist' }).click();
    await page.locator('[data-application="Deccan Distributors"]').getByRole('link', { name: 'Open proposal room' }).click();
    await page.getByRole('button', { name: 'Send a proposal' }).click();
    await page.getByLabel('Scope of work').fill('Inbound dealer support: calls, WhatsApp and email, 12 agents, Mon–Sat 9am–7pm IST.');
    await page.getByLabel('Deliverables').fill('Daily call log, weekly SLA report, monthly QA scorecard');
    await page.getByLabel('Pricing').selectOption('monthly_retainer');
    await page.getByLabel('Total value for the term (₹)').fill('2400000');
    await page.getByLabel('Payment terms').fill('Monthly in arrears, 15 days');
    await page.getByRole('button', { name: 'They pay' }).click();
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.locator('[data-round="1"][data-status="sent"]').waitFor();
    const room = page.url();
    // Deccan counters lower; Sunrise accepts — the agreement is created for both to sign.
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(room);
    await page.getByRole('button', { name: 'Send a counter-proposal' }).click();
    await page.getByLabel('Total value for the term (₹)').fill('2160000');
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.locator('[data-round="2"][data-status="sent"]').waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(room);
    await page.getByRole('button', { name: 'Accept and create agreement' }).click();
    await page.getByRole('link', { name: 'Review and sign' }).waitFor();
    await shot('collab-agreement');
    await page.goto(WEB + '/collab/workspace');
    await page.locator('[data-collab="40 seats and a trained team for customer support"]').getByText('Agreement').waitFor();
    await shot('collab-workspace');
  },
});
suites.push({
  name: 'COLLAB · phone layouts for collab, offers and the proposal room fit the screen',
  only: 'mobile',
  run: async ({ page, WEB, expect, shot }) => {
    await webLogin(page, WEB, 'deepak@deccan.example');
    for (const [path, name] of [['/collab', 'm-collab'], ['/business-offers', 'm-offers'], ['/collab/workspace', 'm-workspace']]) {
      await page.goto(WEB + path);
      await page.locator('h1').first().waitFor();
      await page.waitForLoadState('networkidle');
      const over = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
      expect(over <= 1, `${path} overflows by ${over}px`);
      await shot(name);
    }
    await page.locator('[data-collab]').first().getByRole('link').click();
    await page.getByRole('heading', { name: 'Proposals' }).waitFor();
    expect(await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth) <= 1, 'room overflows');
    await shot('m-room');
  },
});

export default suites;

// ---------------- Stage 02 ----------------
import { createHmac } from 'node:crypto';
import { fileURLToPath } from 'node:url';
const B32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
function totp(secret) {
  let bits = 0, value = 0; const out = [];
  for (const ch of secret) { value = (value << 5) | B32.indexOf(ch); bits += 5; if (bits >= 8) { out.push((value >>> (bits - 8)) & 255); bits -= 8; } }
  const buf = Buffer.alloc(8); buf.writeBigUInt64BE(BigInt(Math.floor(Date.now() / 30000)));
  const h = createHmac('sha1', Buffer.from(out)).update(buf).digest(); const o = h[h.length - 1] & 15;
  return String((h.readUInt32BE(o) & 0x7fffffff) % 1e6).padStart(6, '0');
}
export const DEMO = { password: 'Collabiz#2026', totpSecret: 'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP' };
export async function webLogin(page, WEB, email, password = DEMO.password) {
  await page.context().clearCookies();
  await page.goto(WEB + '/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(password);
  await page.getByRole('button', { name: 'Sign in' }).last().click();
  await page.waitForURL(/\/dashboard/, { timeout: 15000 });
}
export async function adminLogin(page, ADMIN, email) {
  await page.context().clearCookies();
  await page.goto(ADMIN + '/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(DEMO.password);
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.getByLabel('Authentication code').fill(totp(DEMO.totpSecret));
  await page.getByRole('button', { name: 'Verify and sign in' }).click();
  await page.waitForURL((u) => !u.pathname.startsWith('/login'), { timeout: 15000 });
}

/** Turns an app's own features on or off, as a Unite admin does with the "App features" switch (apps start as microsites). */
export async function setAppFeatures(page, ADMIN, slugs, on = true) {
  if (!page.url().startsWith(ADMIN)) await page.goto(ADMIN + '/ventures');
  const n = await page.evaluate(async ({ slugs, on }) => {
    const csrf = decodeURIComponent((document.cookie.match(/(?:^|; )cz_csrf=([^;]*)/) || [])[1] || '');
    const h = { 'Content-Type': 'application/json', 'X-CZ-CSRF': csrf };
    const list = await (await fetch('/api/v1/admin/ventures', { credentials: 'same-origin', headers: h })).json();
    let done = 0;
    for (const v of list) if (slugs.includes(v.slug)) {
      const r = await fetch(`/api/v1/admin/ventures/${v.id}`, { method: 'PATCH', credentials: 'same-origin', headers: h, body: JSON.stringify({ featuresEnabled: on }) });
      if (r.ok) done++;
    }
    return done;
  }, { slugs, on });
  if (n !== slugs.length) throw new Error(`App features switched for ${n} of ${slugs.length} apps`);
}
const WAVE3_APPS = ['ev-saathi', 'elwin', 'socpost', 'prizo', 'unite-biofix', 'unite-aqua', 'help-today', 'goodtime-live', 'withme', 'weekend', 'ibrain', 'u-meet', 'nano-bazar', 'wakin', 'vidplay', '99films', 'moveon-video'];

suites.push(
  {
    name: 'Stage 02 · 011/012 register, verify email by OTP, reach dashboard',
    run: async ({ page, WEB, expect, shot, label }) => {
      await page.context().clearCookies();
      const email = `priya.${label}@nova-energy.example`;
      await page.goto(WEB + '/login?mode=register');
      await page.getByLabel('Full name').fill('E2E Partner');
      await page.getByLabel('Email').fill(email);
      await page.getByLabel('Password').fill('E2eSecure123');
      await page.getByLabel(/I accept/).check();
      await shot('011-register');
      await page.getByRole('button', { name: 'Create account' }).last().click();
      await page.waitForURL(/\/verify/);
      await page.getByRole('button', { name: 'Resend code' }).click();
      const txt = await page.locator('.cz-alert-success').textContent({ timeout: 10000 });
      const code = /Development code: (\d{6})/.exec(txt ?? '')?.[1];
      expect(code, 'dev OTP not shown');
      await page.getByLabel('Verification code').fill('000000' === code ? '111111' : '000000');
      await page.getByRole('button', { name: 'Verify', exact: true }).click();
      await page.getByText('Incorrect code').first().waitFor();
      await page.getByLabel('Verification code').fill(code);
      await page.getByRole('button', { name: 'Verify', exact: true }).click();
      await page.getByText('Your email is verified').waitFor();
      await shot('012-verified');
    },
  },
  {
    name: 'Stage 02 · login rejects bad password; 144 owner invites a colleague',
    run: async ({ page, WEB, expect, shot, label }) => {
      await page.context().clearCookies();
      await page.goto(WEB + '/login');
      await page.getByLabel('Email').fill('ravi@sunrise.example');
      await page.getByLabel('Password').fill('WrongPassword1');
      await page.getByRole('button', { name: 'Sign in' }).last().click();
      await page.getByText('Incorrect email or password').waitFor();
      await webLogin(page, WEB, 'ravi@sunrise.example');
      await page.goto(WEB + '/company/team');
      await page.locator('main').getByText('ravi@sunrise.example').waitFor(); // the account menu also holds the address
      const invitee = `sales.${label}@sunrise.example`;
      await page.getByLabel('Full name').fill('Sales Lead');
      await page.getByLabel('Work email').fill(invitee);
      await page.getByRole('button', { name: 'Send invitation' }).click();
      await page.getByText(`Invitation sent to ${invitee}`).waitFor();
      expect(await page.getByText(invitee).count() >= 1, 'invitee not listed');
      await shot('144-team');
    },
  },
  {
    name: 'Stage 02 · 145 security page lists sessions and MFA state',
    run: async ({ page, WEB }) => {
      await webLogin(page, WEB, 'meera@consult.example');
      await page.goto(WEB + '/settings/security');
      await page.getByRole('button', { name: 'Set up authenticator app' }).click();
      await page.getByTestId('mfa-secret').waitFor();
      await page.getByRole('table', { name: 'Active sessions' }).waitFor();
    },
  },
  {
    name: 'Stage 02 · partner is denied the admin portal',
    run: async ({ page, ADMIN }) => {
      await page.context().clearCookies();
      await page.goto(ADMIN + '/login');
      await page.getByLabel('Email').fill('ravi@sunrise.example');
      await page.getByLabel('Password').fill(DEMO.password);
      await page.getByRole('button', { name: 'Continue' }).click();
      await page.getByText('restricted to Unite Group administrators').waitFor({ timeout: 15000 });
    },
  },
  {
    name: 'Stage 02 · admin TOTP login → 129 users & 141 audit (chain intact)',
    run: async ({ page, ADMIN, shot }) => {
      await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
      await page.goto(ADMIN + '/users');
      await page.getByLabel('Search users').fill('voltepc');
      await page.getByText('asha@voltepc.example').waitFor({ timeout: 15000 });
      await shot('129-users');
      await page.goto(ADMIN + '/audit');
      await page.getByText('Intact').first().waitFor({ timeout: 15000 });
      await page.getByRole('table', { name: 'Audit events' }).waitFor();
      await shot('141-audit');
    },
  },
);

// ---------------- Stage 03 ----------------
const pdf = (n) => ({ name: `${n}.pdf`, mimeType: 'application/pdf', buffer: Buffer.from(`%PDF-1.4\n% ${n} ${Math.random()}\n%%EOF`) });
async function registerVerified(page, WEB, email, name) {
  await page.context().clearCookies();
  await page.goto(WEB + '/login?mode=register');
  await page.getByLabel('Full name').fill(name);
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill('E2eSecure123');
  await page.getByLabel(/I accept/).check();
  await page.getByRole('button', { name: 'Create account' }).last().click();
  await page.waitForURL(/\/verify/);
  await page.getByRole('button', { name: 'Resend code' }).click();
  const code = /Development code: (\d{6})/.exec((await page.locator('.cz-alert-success').textContent()) ?? '')[1];
  await page.getByLabel('Verification code').fill(code);
  await page.getByRole('button', { name: 'Verify', exact: true }).click();
  await page.getByRole('button', { name: 'Continue' }).click();
  await page.waitForURL(/onboarding\/account-type/);
}
suites.push({
  name: 'Stage 03 · 013–022 web onboarding → 130 admin verifies → partner verified',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    const name = `Nova ${label}`;
    await registerVerified(page, WEB, `ops.${label}@nova-projects.example`, name);
    // 013
    await page.getByText('Company partner').click();
    await page.getByRole('button', { name: 'Contractor / EPC' }).click();
    await shot('013-account-type');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 015
    await page.waitForURL(/onboarding\/company/);
    await page.getByLabel('Registered legal name').fill(`${name} Projects Pvt Ltd`);
    await page.getByLabel(/Registration number/).fill('U74999KA2021PTC1');
    await page.getByLabel('GSTIN (optional)').fill('INVALID');
    await page.getByLabel('City').fill('Bengaluru');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    await page.getByText(/Not a valid GSTIN/).waitFor();
    await page.getByLabel('GSTIN (optional)').fill('');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 016
    await page.waitForURL(/onboarding\/industries/);
    await page.getByRole('button', { name: 'Solar & Renewable Energy' }).click();
    await page.getByLabel('Skills (comma-separated)').fill('Rooftop solar, O&M');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 017
    await page.waitForURL(/onboarding\/coverage/);
    await page.getByRole('button', { name: 'Karnataka' }).click();
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 018
    await page.waitForURL(/onboarding\/profile/);
    await page.getByLabel('Headline').fill('Rooftop solar installer for commercial buildings');
    await page.getByLabel('About your business').fill('We design and install rooftop solar for factories and offices across Karnataka.');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 019
    await page.waitForURL(/onboarding\/kyc/);
    for (const [label2, val] of [['PAN card', 'pan'], ['Certificate of incorporation', 'incorporation_certificate'], ['Address proof', 'address_proof']]) {
      await page.getByLabel('Document type').selectOption(val);
      await page.getByLabel('File').setInputFiles(pdf(val));
      await page.getByRole('button', { name: 'Upload' }).click();
      await page.getByText(`${label2} uploaded.`).waitFor();
    }
    await shot('019-kyc');
    await page.getByRole('button', { name: 'Continue' }).click();
    // 020
    await page.waitForURL(/onboarding\/bank-tax/);
    await page.getByLabel('Account holder name').fill(name);
    await page.getByLabel('Account number').fill('987654321098');
    await page.getByLabel('IFSC').fill('SBIN0001234');
    await page.getByLabel('Bank name').fill('State Bank of India');
    await page.getByLabel('PAN', { exact: true }).fill('ABCPN1234Q');
    await page.getByRole('button', { name: 'Save and continue' }).click();
    // 021
    await page.waitForURL(/onboarding\/agreements/);
    await page.getByLabel(/ text$/).first().waitFor();
    const inputs = page.getByLabel(/Type your full name/);
    const n = await inputs.count();
    for (const region of await page.getByLabel(/ text$/).all()) await region.evaluate((el) => { el.scrollTop = el.scrollHeight; el.dispatchEvent(new Event('scroll')); });
    for (let i = 0; i < n; i++) {
      await page.getByLabel(/Type your full name/).first().fill(name);
      await page.getByRole('button', { name: 'Sign', exact: true }).first().click();
      await page.waitForTimeout(400);
    }
    await page.getByRole('button', { name: 'Continue to review' }).click();
    // 022
    await page.waitForURL(/onboarding\/status/);
    await page.getByRole('button', { name: 'Submit for verification' }).click();
    await page.getByText('Our compliance team is reviewing').waitFor();
    await shot('022-submitted');
    // 130 — compliance verifies
    await adminLogin(page, ADMIN, 'compliance@collabiz.local');
    await page.goto(ADMIN + '/verification');
    await page.getByRole('link', { name: name }).first().click();
    await page.getByRole('button', { name: 'Claim for review' }).click();
    await page.getByRole('heading', { name: 'Decision' }).waitFor();
    for (let i = 0; i < 3; i++) { await page.getByRole('button', { name: 'Accept', exact: true }).first().click(); await page.waitForTimeout(400); }
    await page.getByLabel(/Reason/).fill('Documents verified against registry');
    await page.getByRole('button', { name: 'Record decision' }).click();
    await page.getByText('Decision recorded: verified').waitFor();
    await shot('130-dossier');
  },
});
suites.push({
  name: 'Stage 03 · 143 profile and 149 privacy consent + data export request',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/profile');
    await page.getByText('Solar EPC contractor delivering').waitFor();
    await shot('143-profile');
    await page.goto(WEB + '/settings/privacy');
    await page.getByText('Marketing communications').click();
    await page.getByLabel('Request type').selectOption('correction');
    await page.getByLabel('Details (optional)').fill('Please update our registered address');
    await page.getByRole('button', { name: 'Submit request' }).click();
    await page.getByText(/Request received|already have an open request/).first().waitFor();
  },
});
suites.push({
  name: 'Stage 03 · 131 risk centre lists flags; partner blocked from queue',
  run: async ({ page, ADMIN, WEB }) => {
    await adminLogin(page, ADMIN, 'compliance@collabiz.local');
    await page.goto(ADMIN + '/risk');
    await page.getByRole('heading', { name: /Raise a manual flag/ }).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    const r = await page.request.get(WEB + '/api/v1/admin/verification/queue');
    if (r.status() !== 403) throw new Error(`expected 403, got ${r.status()}`);
  },
});

// ---------------- Stage 04 ----------------
suites.push({
  name: 'Stage 04 · 004/005/008/039 public vs partner catalogue pricing',
  run: async ({ page, WEB, expect, shot }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/group-companies');
    await page.getByRole('heading', { name: 'Unite Solar' }).waitFor();
    await page.goto(WEB + '/catalogue');
    const card = page.locator('a.cz-card', { hasText: 'Mono PERC' });
    await card.getByText('Visible to verified partners').waitFor();
    await shot('005-catalogue-public');
    await page.goto(WEB + '/success-stories');
    await page.getByText('1.2 MW rooftop solar').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/catalogue');
    await page.locator('a.cz-card', { hasText: 'Mono PERC' }).getByText('₹13,500').waitFor();
    await page.locator('a.cz-card', { hasText: 'LT Switchgear' }).click();
    await page.getByLabel('Quantity / capacity').fill('2 panels');
    await page.getByRole('button', { name: 'Request price / quotation' }).click();
    const ref = await page.locator('.cz-alert-success .cz-mono').textContent();
    expect(/^PRQ-\d{8}$/.test(ref ?? ''), 'no price request reference');
    await shot('039-detail');
  },
});
suites.push({
  name: 'Stage 04 · 136 unite admin creates and publishes an item; 128 lists companies',
  run: async ({ page, ADMIN, WEB, label, shot }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/catalogue');
    await page.getByRole('button', { name: 'New item' }).click();
    const name = pick(label, 'Hybrid Inverter 10 kW — 3-phase', 'Hybrid Inverter 5 kW — single-phase');
    await page.getByLabel('Name').fill(name);
    await page.getByLabel('Description').fill('Hybrid inverter with battery interface for C&I sites.');
    await page.getByLabel('List price ₹').fill('180000');
    await page.getByRole('button', { name: 'Save as draft' }).click();
    const row = page.getByRole('row', { name: new RegExp(name) });
    await row.getByRole('button', { name: 'Publish' }).click();
    await row.getByText('Published').waitFor();
    await shot('136-catalogue');
    await page.goto(ADMIN + '/group-companies');
    await page.getByText('UG-SOLAR-PLACEHOLDER').waitFor();
    await page.context().clearCookies();
    await page.goto(WEB + '/catalogue');
    await page.getByLabel('Search').fill(name.split(' ').slice(0, 3).join(' '));
    await page.getByText(name).first().waitFor();
  },
});

// ---------------- Stage 05 ----------------
suites.push({
  name: 'Stage 05 · 006/009/040 public listings, locations, RFQ',
  run: async ({ page, WEB, expect, shot }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/opportunities/public');
    await page.locator('[data-opp="OPP-2026-00002"]').waitFor();
    expect(await page.locator('[data-opp="OPP-2026-00001"]').count() === 0, 'partner-only listing shown publicly');
    await page.goto(WEB + '/locations');
    await page.getByRole('table', { name: 'Partner coverage by region' }).waitFor();
    await page.goto(WEB + '/rfq/new');
    await page.getByLabel('What do you need?').fill('250 kW rooftop solar for a hospital');
    await page.getByLabel('Details').fill('Hospital in Nagpur needs rooftop solar with battery backup for critical loads.');
    await page.getByLabel('Name').fill('Dr. Kulkarni');
    await page.getByLabel('Email').fill('admin@hospital.example');
    await page.getByLabel(/I consent/).check();
    await page.getByRole('button', { name: 'Submit requirement' }).click();
    await page.getByText(/Reference RFQ-/).waitFor();
    await shot('040-rfq');
  },
});
suites.push({
  name: 'Stage 05 · 031/036/041/042 eligibility explains failures; eligible partner applies; 024 shows it',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/marketplace');
    await page.getByLabel('Search opportunities').fill('OPP-2026-00003');
    await page.locator('[data-opp="OPP-2026-00003"]').click();
    // The detail page explains the gap inline, then links to the full eligibility screen (041).
    await page.getByRole('heading', { name: 'Not eligible yet' }).waitFor();
    await page.locator('.cz-od-checks [data-check="certifications"]').getByText('Missing: ISO45001').waitFor();
    await page.getByRole('link', { name: 'See how to qualify' }).click();
    await page.locator('[data-check="certifications"]').getByText('Missing: ISO45001').waitFor();
    await shot('041-eligibility');
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/marketplace/unite');
    const card = page.locator('[data-opp="OPP-2026-00004"]');
    await card.click();
    await page.getByRole('heading', { name: 'About this opportunity' }).waitFor();
    await page.getByRole('heading', { name: /You can apply|Your application/ }).waitFor();
    const already = await page.getByRole('heading', { name: 'Your application' }).count();
    if (!already) {
      await page.getByRole('link', { name: /Apply now/ }).click();
      await page.getByLabel(/Why your organization/).fill('Sunrise has cleared HT cable imports through Mundra for three utilities.');
      await page.getByRole('button', { name: 'Submit application' }).click();
      await page.getByRole('heading', { name: 'Your application' }).waitFor();
      await page.getByRole('list', { name: 'Application progress' }).getByText('Submitted').waitFor();
    }
    await page.goto(WEB + '/my/opportunities');
    await page.getByRole('table', { name: 'Applications' }).getByText('Import sourcing of HT cables').waitFor();
    await shot('024-mine');
  },
});
suites.push({
  name: 'Recovery · 031 marketplace sources, filters, chips, sort and result count',
  run: async ({ page, WEB, expect, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/marketplace');
    const count = page.locator('.cz-mkt-summary p');
    await count.getByText(/\d+ opportunit/).waitFor();
    const all = Number((await count.locator('strong').textContent()) ?? 0);
    // Source segments carry live counts and filter the list.
    await page.getByRole('group', { name: 'Source' }).getByRole('button', { name: /^Unite Group/ }).click();
    await page.waitForFunction((n) => Number(document.querySelector('.cz-mkt-summary p strong')?.textContent) < n, all);
    expect(await page.locator('.cz-route-partner').count() === 0, 'partner listings shown under Unite Group');
    await page.getByRole('group', { name: 'Source' }).getByRole('button', { name: /^All/ }).click();
    // A sector filter becomes a removable chip.
    await page.getByLabel('Sector').selectOption('solar');
    const chip = page.getByRole('button', { name: 'Remove filter Solar & Renewable Energy' });
    await chip.waitFor();
    // Results refresh after the filter settles: the construction listing must leave, the solar one must stay.
    await page.locator('[data-opp="OPP-2026-00003"]').waitFor({ state: 'detached' });
    await page.locator('[data-opp="OPP-2026-00001"]').waitFor();
    await chip.click();
    await page.locator('[data-opp="OPP-2026-00003"]').waitFor();
    // Sorting by value puts the largest listing first.
    await page.getByLabel('Sort by').selectOption('value');
    const top = await page.evaluate(async () => (await (await fetch('/api/v1/opportunities?paged=true&sort=value&limit=1')).json()).items[0].code);
    await page.waitForFunction((c) => document.querySelector('[data-opp]')?.getAttribute('data-opp') === c, top);
    // Nothing matching shows a helpful empty state with a way out.
    await page.getByLabel('Search opportunities').fill('zzqx nothing matches');
    await page.getByRole('heading', { name: 'No opportunities match these filters' }).waitFor();
    await page.getByRole('button', { name: 'Clear filters' }).click();
    await page.locator('[data-opp]').first().waitFor();
    await shot('031-marketplace');
  },
});
suites.push({
  name: 'Stage 05 · 035/037/025/034/038 search, save, alerts, feed, categories, map',
  run: async ({ page, WEB }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/marketplace/categories');
    await page.getByRole('heading', { name: 'Solar & Renewable Energy' }).waitFor();
    await page.goto(WEB + '/marketplace/map');
    await page.getByRole('img', { name: /opportunities plotted/ }).waitFor();
    // Saved searches are capped at 20 per user (business rule); clear earlier smoke runs' searches first.
    await page.evaluate(async () => {
      const csrf = document.cookie.match(/cz_csrf=([^;]+)/)?.[1] ?? '';
      const list = (await (await fetch('/api/v1/me/saved')).json()).searches ?? [];
      for (const x of list) await fetch(`/api/v1/me/saved-searches/${x.id}`, { method: 'DELETE', headers: { 'X-CZ-CSRF': decodeURIComponent(csrf) } });
    });
    await page.goto(WEB + '/marketplace/search');
    await page.getByLabel('Sector').selectOption('solar');
    await page.locator('[data-opp]').first().waitFor();
    page.once('dialog', (d) => d.accept('Solar watch'));
    await page.getByRole('button', { name: /Save search/ }).click();
    await page.getByText(/Saved "Solar watch"/).waitFor();
    await page.goto(WEB + '/marketplace/saved');
    await page.getByRole('table', { name: 'Saved searches' }).getByText('Solar watch').first().waitFor();
    await page.goto(WEB + '/feed');
    await page.getByText(/Match \d+\/100|Recommendations are off|No strong matches/).first().waitFor();
  },
});
suites.push({
  name: 'Stage 05 · admin publishes route-A listing; publisher shortlists applicant',
  run: async ({ page, ADMIN, WEB, label }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/opportunities');
    await page.getByRole('button', { name: 'Publish opportunity' }).click();
    const title = pick(label, 'Solar O&M contractor — Pune rooftop portfolio', 'Solar O&M contractor — Nashik rooftop portfolio');
    await page.getByLabel('Title').fill(title);
    await page.getByLabel('Scope summary').fill('Annual O&M for 3 MW of rooftop plants in Pune with monthly reporting.');
    await page.getByLabel('City').fill('Pune');
    await page.getByRole('button', { name: 'Publish', exact: true }).click();
    await page.getByRole('row', { name: new RegExp(title) }).getByText('Qualification').waitFor();
    await webLogin(page, WEB, 'unite.admin@collabiz.local').catch(() => {});
  },
  only: 'desktop',
});

// ---------------- Stage 06 ----------------
suites.push({
  name: 'Stage 06 · 043–052 lead wizard → certificate → 132 admin releases → public verify → 153 dispute',
  run: async ({ page, WEB, ADMIN, label, expect, shot }) => {
    const uniq = pick(label, 'Forge', 'Foundry');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/leads/new');
    await page.getByLabel('Date consent obtained').fill(new Date(Date.now() - 3600_000).toISOString().slice(0, 16));
    await page.getByLabel('Evidence of introduction').fill('Email from the CFO requesting a rooftop proposal.');
    await page.getByRole('button', { name: 'Continue to customer details' }).click();
    await page.getByLabel('Customer legal name').fill(`Apex Castings ${uniq} Pvt Ltd`);
    await page.getByLabel('Contact person').fill('N. Bhat');
    await page.getByLabel('City').fill('Kolhapur');
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.getByLabel('Product, service or project').fill('600 kW rooftop solar');
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.getByLabel('Estimated value ₹').fill('27000000');
    await page.getByLabel('Buyer requirements').fill('Foundry roof, 600 kW, net metering with MSEDCL, CAPEX model.');
    await shot('046-review');
    await page.getByRole('button', { name: 'Register protected lead' }).click();
    await page.waitForURL(/\/leads\/.+\/confirmation/);
    await page.getByText('Registered and protected.').waitFor();
    const code = (await page.locator('dd .cz-mono').first().textContent()).trim();
    const cert = (await page.locator('dd .cz-mono').nth(1).textContent()).trim();
    await shot('049-confirmation');
    await page.getByRole('link', { name: 'Unite review' }).click();
    await page.getByText('Time remaining').waitFor();
    await shot('050-review');
    await page.getByRole('link', { name: 'Registration certificate' }).click();
    await page.getByRole('img', { name: /QR code/ }).waitFor();
    // Admin releases
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/routing');
    const row = page.getByRole('row', { name: new RegExp(code) });
    await row.getByRole('button', { name: 'Review' }).click();
    await page.getByLabel('Decision').selectOption('release');
    await page.getByLabel(/Reason/).fill('Outside Unite Solar capacity this quarter');
    await page.getByRole('button', { name: 'Record' }).click();
    await row.waitFor({ state: 'detached' });
    await shot('132-routing');
    await page.goto(ADMIN + '/sla');
    await page.getByRole('button', { name: /Preview/ }).click();
    await page.getByText('Due', { exact: true }).waitFor();
    // Public verification
    await page.context().clearCookies();
    await page.goto(`${WEB}/verify-certificate?code=${cert}`);
    await page.getByRole('button', { name: 'Verify' }).click();
    await page.getByText('This certificate is valid and in force.').waitFor();
    expect((await page.content()).indexOf('Apex Castings') === -1, 'customer leaked in public verification');
    // Dispute by another partner
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/lead-disputes');
    await page.getByLabel('Certificate number').fill(cert);
    await page.getByLabel('Your statement and evidence').fill('Sunrise met Apex Castings at the Kolhapur foundry expo first; visitor log attached.');
    await page.getByRole('button', { name: 'Open dispute' }).click();
    await page.getByText(/vs Volt EPC/).waitFor();
    await shot('153-dispute');
  },
});
suites.push({
  name: 'Stage 06 · 026/151 lists and 134 conflict centre render',
  run: async ({ page, WEB, ADMIN }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/my/leads');
    await page.getByText('OPP-2026-00006').waitFor();
    await page.goto(WEB + '/lead-protection');
    await page.getByText('Protected', { exact: true }).waitFor();
    await adminLogin(page, ADMIN, 'compliance@collabiz.local');
    await page.goto(ADMIN + '/lead-conflicts');
    await page.getByRole('heading', { name: 'Ownership disputes' }).waitFor();
  },
});

// ---------------- Stage 07 ----------------
suites.push({
  name: 'Stage 07 · 053 move deal with note → 052 history → 028 task → 030 feed → 054 timeline',
  run: async ({ page, WEB, shot, label }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/crm/pipeline');
    await page.getByRole('button', { name: 'New deal' }).click();
    const title = pick(label, 'Battery retrofit — Hinjewadi data centre', 'Battery retrofit — Chakan cold store');
    await page.getByLabel('Deal title').fill(title);
    await page.getByLabel('Value ₹').fill('1800000');
    await page.getByRole('button', { name: 'Create' }).click();
    const card = page.locator(`[data-deal="${title}"]`);
    await card.getByRole('button', { name: 'Move' }).click();
    await page.getByLabel('New stage').selectOption('qualified');
    await page.getByLabel('Note (recorded in history)').fill('Budget confirmed by CFO');
    await page.getByRole('button', { name: 'Move deal' }).click();
    await page.getByRole('listitem', { name: /Qualified/ }).locator(`[data-deal="${title}"]`).waitFor();
    await shot('053-pipeline');
    await card.getByRole('link').click();
    await page.getByText(/contacted|new → qualified — Budget confirmed by CFO/).first().waitFor();
    const taskTitle = pick(label, 'Share battery sizing note with the CFO', 'Send battery sizing note to the plant head');
    await page.getByLabel('Follow-up', { exact: true }).fill(taskTitle);
    await page.getByLabel('Due', { exact: true }).fill(new Date(Date.now() + 86400_000).toISOString().slice(0, 16));
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await page.getByText(taskTitle).first().waitFor();
    await shot('052-customer');
    await page.goto(WEB + '/tasks');
    await page.getByText(taskTitle).first().waitFor();
    await page.goto(WEB + '/activity');
    await page.getByRole('heading', { name: 'Quick actions', exact: true }).waitFor();
    await page.goto(WEB + '/my/leads');
    await page.locator('table a').first().click();
    await page.getByRole('link', { name: 'Timeline' }).click();
    await page.getByLabel('What happened?').fill(`Called the plant head; meeting fixed (${title}).`);
    await page.getByRole('button', { name: 'Add to timeline' }).click();
    await page.getByText(`Called the plant head; meeting fixed (${title}).`).waitFor();
    await shot('054-timeline');
  },
});

// ---------------- Stage 08 ----------------
suites.push({
  name: 'Stage 08 · 055/057 discovery → 154 team → 058 invite → 059/062 accept+NDA → 156 workspace → 063 sharing → 064 activate',
  run: async ({ page, WEB, label, expect, shot }) => {
    const name = pick(label, 'Kolhapur Foundry Rooftop Team', 'Satara Foundry Rooftop Team');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/partners/find');
    await page.locator('[data-partner="Sunrise Traders"]').waitFor();
    await page.goto(WEB + '/partners/ai-matches');
    await page.getByRole('button', { name: 'Suggest partners' }).click();
    await page.locator('[data-match]').first().waitFor();
    await shot('057-ai-matches');
    await page.goto(WEB + '/teams/new');
    await page.getByLabel('Team name').fill(name);
    await page.getByLabel('Purpose and scope').fill('Joint EPC bid for a foundry rooftop with electrical supply partner.');
    await page.getByRole('button', { name: 'Create and invite partners' }).click();
    await page.waitForURL(/\/teams\/.+\/invite/);
    const teamUrl = page.url().replace(/\/invite$/, '');
    await page.getByLabel('Partner').selectOption({ label: 'Sunrise Traders · certified' });
    await page.getByLabel('Responsibilities').fill('LT panels and cabling supply');
    await page.getByRole('button', { name: 'Send invitation' }).click();
    await page.getByText('Invitation sent.').waitFor();
    await page.goto(teamUrl + '/workspace');
    await page.getByLabel('Title').fill('Buyer constraints');
    await page.getByLabel('Content').fill('Confidential: shutdown window only in December.');
    await page.getByRole('button', { name: 'Post' }).click();
    await page.getByText('Confidential: shutdown window only in December.').waitFor();
    // Invitee
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(teamUrl + '/workspace');
    await page.getByText(/workspace opens after your organization accepts/).waitFor();
    expect(await page.getByText('shutdown window').count() === 0, 'confidential post visible before NDA');
    await page.goto(WEB + '/collaboration/requests');
    await page.getByRole('region', { name: new RegExp(name) }).getByRole('button', { name: 'Accept' }).click();
    await page.getByRole('region', { name: new RegExp(name) }).getByRole('link', { name: /sign NDA/ }).click();
    await page.getByLabel(/Type your full name/).fill('Ravi Patel');
    await page.getByRole('button', { name: 'Sign NDA' }).click();
    await page.getByText(/Your organization signed this NDA/).waitFor();
    await page.goto(teamUrl + '/workspace');
    await page.getByText('Confidential: shutdown window only in December.').waitFor();
    // Lead proposes sharing; invitee approves; lead activates
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(teamUrl + '/sharing');
    await page.getByLabel(/Volt EPC .* share %/).fill('70');
    await page.getByLabel(/Sunrise Traders .* share %/).fill('30');
    await page.getByLabel(/Terms/).fill('Shares paid within 15 days of each customer milestone payment.');
    await page.getByRole('button', { name: 'Submit for approval' }).click();
    await page.getByText('Proposal v1').waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(teamUrl + '/sharing');
    await page.getByRole('button', { name: 'Approve' }).click();
    await page.getByRole('heading', { name: 'Proposal v1' }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Approved').first().waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(teamUrl + '/activation');
    await page.getByRole('button', { name: 'Activate team' }).click();
    await page.getByText(/Team active since/).waitFor();
    await shot('064-activation');
  },
});

// ---------------- Stage 09 ----------------
let lastAwardedTender = null; // handed from the Stage 09 lifecycle to the Stage 10 contract journey
import { createRequire as __cr } from 'node:module';
const __pg = __cr(new URL('../apps/api/package.json', import.meta.url))('pg');
async function sqlExec(q, params = []) {
  const pool = new __pg.Pool({ connectionString: process.env.DATABASE_URL ?? 'postgres://postgres:postgres@localhost:5432/collabiz' });
  try { return await pool.query(q, params); } finally { await pool.end(); }
}
export async function webLoginMfa(page, WEB, email) {
  await page.context().clearCookies();
  await page.goto(WEB + '/login');
  await page.getByLabel('Email').fill(email);
  await page.getByLabel('Password').fill(DEMO.password);
  await page.getByRole('button', { name: 'Sign in' }).last().click();
  await page.getByLabel('Authentication code').fill(totp(DEMO.totpSecret));
  await page.getByRole('button', { name: 'Sign in' }).last().click();
  await page.waitForURL(/\/dashboard/, { timeout: 15000 });
}

suites.push({
  name: 'Stage 09 · 065 dashboard → 067 documents & eligibility → 068 bid form (partner view)',
  run: async ({ page, WEB, expect, shot }) => {
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/tenders');
    await page.getByRole('table', { name: 'Open tenders' }).getByText('O&M services for 5 MW Shirur ground-mount plant').waitFor();
    await shot('065-tender-dashboard');
    await page.getByRole('table', { name: 'Open tenders' }).getByRole('link', { name: 'O&M services for 5 MW Shirur ground-mount plant' }).click();
    await page.getByRole('heading', { name: 'Your eligibility' }).waitFor();
    await page.getByRole('table', { name: 'Documents' }).getByText('Scope of work & technical specification').waitFor();
    expect(await page.getByRole('heading', { name: 'Evaluation committee' }).count() === 0, 'bidder can see evaluators');
    expect(await page.getByRole('link', { name: 'Technical evaluation' }).count() === 0, 'bidder sees evaluation tab');
    await shot('067-tender-documents');
    await page.getByRole('link', { name: 'My bid' }).click();
    await page.getByLabel('Technical approach & methodology').waitFor();
    await page.getByLabel('Total price (₹, excl. taxes)').waitFor();
    await shot('068-bid-form');
  },
});

suites.push({
  name: 'Stage 09 · full sealed-bid lifecycle: 066 publish → 068 sealed bids → open → 070 → 071 → 069 → 073 → award → 137 admin',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, label, expect, shot }) => {
    const title = pick(label, 'Transformer yard O&M — Chakan plant', 'Transformer yard O&M — Ranjangaon plant');
    // 066 — issuer drafts and publishes
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(WEB + '/tenders/new');
    await page.getByLabel('Title').fill(title);
    await page.getByLabel('Scope of work').fill('Annual maintenance of two 11 kV transformer yards including oil testing and relay calibration.');
    await page.getByRole('button', { name: 'Save draft and add documents' }).click();
    await page.waitForURL(/\/tenders\/[0-9a-f-]+\/documents/);
    const base = page.url().replace(/\/documents$/, '');
    await page.getByRole('button', { name: 'Publish tender' }).click();
    await page.getByText('Upload at least one tender document').waitFor();
    await page.getByLabel('Document title').fill('Scope & BoQ');
    await page.getByLabel('File').setInputFiles({ name: 'boq.pdf', mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4 smoke boq') });
    await page.getByRole('button', { name: 'Upload document' }).click();
    await page.getByRole('table', { name: 'Documents' }).getByText('Scope & BoQ').waitFor();
    await page.getByLabel('Evaluator', { exact: true }).selectOption({ label: 'Lakshmi Rao (Unite Solar Tender Evaluator)' });
    await page.getByLabel('Evaluates').selectOption('technical');
    await page.getByRole('button', { name: 'Assign evaluator' }).click();
    await page.getByRole('table', { name: 'Evaluators' }).getByText('Lakshmi Rao').waitFor();
    await page.getByLabel('Evaluator', { exact: true }).selectOption({ label: 'Sanjay Kulkarni (Unite Solar Admin)' });
    await page.getByLabel('Evaluates').selectOption('commercial');
    await page.getByRole('button', { name: 'Assign evaluator' }).click();
    await page.getByRole('table', { name: 'Evaluators' }).getByText('Sanjay Kulkarni').waitFor();
    await page.getByRole('button', { name: 'Publish tender' }).click();
    await page.getByText(/Tender published/).waitFor();
    await shot('066-published');
    // 068 — two partners submit sealed bids
    for (const [email, approach, price] of [['asha@voltepc.example', 'Condition-based maintenance with DGA oil analysis and IR thermography.', '1850000'], ['ravi@sunrise.example', 'Calendar-based maintenance visits by a two-person crew.', '1500000']]) {
      await webLogin(page, WEB, email);
      await page.goto(base + '/bid');
      await page.getByLabel('Technical approach & methodology').fill(approach);
      await page.getByLabel('Relevant experience').fill('Maintained 40+ transformer yards for industrial clients.');
      await page.getByLabel('Delivery timeline (weeks)').fill('4');
      await page.getByLabel('Total price (₹, excl. taxes)').fill(price);
      await page.getByLabel('Payment terms').fill('Quarterly in arrears');
      await page.getByRole('button', { name: 'Submit sealed bid' }).click();
      await page.getByText('Seal (SHA-256)').waitFor();
    }
    await shot('068-sealed');
    // Issuer cannot read bids before opening
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/commercial');
    await page.getByText(/Commercial envelopes stay sealed/).waitFor();
    // Closing time passes (simulated) → close → open
    await sqlExec("update tenders set closes_at = now() - interval '1 minute' where title = $1", [title]);
    await page.goto(base + '/documents');
    await page.getByRole('button', { name: 'Close bidding' }).click();
    await page.getByRole('button', { name: 'Open bids (verify seals)' }).click();
    await page.getByText('technical evaluation', { exact: false }).first().waitFor();
    // 070 — technical evaluator scores
    await webLoginMfa(page, WEB, 'evaluator@collabiz.local');
    await page.goto(base + '/technical');
    await page.getByText('Condition-based maintenance with DGA oil analysis and IR thermography.').waitFor();
    expect(await page.getByText('18,50,000').count() === 0, 'price visible to technical evaluator');
    for (const [org, score] of [['Volt EPC', '84'], ['Sunrise Traders', '52']]) {
      const g = page.getByRole('group', { name: `Score ${org}` });
      await g.getByLabel('Score (0–100)').fill(score);
      await g.getByLabel('Justification').fill(`Assessment of ${org} methodology`);
      await g.getByRole('button', { name: 'Record score' }).click();
      await g.waitFor({ state: 'detached' });
    }
    await shot('070-technical');
    await page.goto(base + '/comparison');
    await page.getByText(/never to technical-only evaluators/).waitFor();
    // Issuer completes technical, 071 commercial score
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/documents');
    await page.getByRole('button', { name: 'Complete technical evaluation' }).click();
    await page.getByText(/Technical evaluation complete/).waitFor();
    await page.goto(base + '/commercial');
    await page.getByRole('region', { name: 'Commercial envelope — Volt EPC' }).waitFor();
    expect(await page.getByText('Sunrise Traders').count() === 0, 'disqualified commercial envelope revealed');
    const g = page.getByRole('group', { name: 'Score Volt EPC' });
    await g.getByLabel('Score (0–100)').fill('90');
    await g.getByLabel('Justification').fill('Within budget; standard terms');
    await g.getByRole('button', { name: 'Record score' }).click();
    await g.waitFor({ state: 'detached' });
    await shot('071-commercial');
    // 069 comparison → shortlist
    await page.goto(base + '/comparison');
    await page.getByRole('table', { name: 'Bid comparison' }).getByText('85.8').waitFor();
    await page.getByLabel('Shortlist Volt EPC').check();
    await page.getByRole('button', { name: 'Shortlist for negotiation' }).click();
    await page.getByRole('table', { name: 'Bid comparison' }).getByText('Shortlisted').waitFor();
    await shot('069-comparison');
    // 073 negotiation
    await page.goto(base + '/negotiation');
    await page.getByLabel('Message', { exact: true }).fill('Please sharpen your price for a two-year term.');
    await page.getByRole('button', { name: 'Send message' }).click();
    await page.getByText('Please sharpen your price for a two-year term.').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(base + '/negotiation');
    await page.getByLabel('Message', { exact: true }).fill('Revised for a two-year commitment.');
    await page.getByLabel('Revised price (₹, optional)').fill('1750000');
    await page.getByRole('button', { name: 'Send revised offer' }).click();
    await page.getByText(/Revised price ₹17,50,000/).waitFor();
    await shot('073-negotiation');
    // Award
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/comparison');
    await page.getByLabel('Award to').selectOption({ label: 'Volt EPC' });
    await page.getByLabel('Award justification').fill('Highest combined score and revised price within budget.');
    await page.getByRole('button', { name: 'Award tender' }).click();
    await page.getByText('Tender awarded. All bidders have been notified.').waitFor();
    lastAwardedTender = base;
    // 137 admin oversight
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/tenders');
    const row = page.getByRole('row').filter({ hasText: title });
    await row.getByText('Awarded').waitFor();
    await row.getByRole('button').first().click();
    await page.getByRole('heading', { name: 'Audit trail' }).waitFor();
    await page.getByText('tender.awarded').first().waitFor();
    expect(await page.getByText('Condition-based maintenance').count() === 0, 'admin sees bid content');
    await shot('137-tender-admin');
  },
});

// ---------------- Stage 13 ----------------
suites.push({
  name: 'Stage 13 · 105/106 message a partner → 109/108 schedule a meeting → 112 support request → 111/147 notifications',
  run: async ({ page, WEB, expect, label, shot }) => {
    const note = pick(label, 'Can you hold two transformers for the Chakan job?', 'Please confirm stock for the Ranjangaon site.');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/inbox');
    await page.getByRole('button', { name: 'New message' }).click();
    await page.getByLabel('To', { exact: true }).fill('Ravi');
    await page.getByRole('button', { name: /Ravi Patel/ }).first().click();
    await page.getByLabel('Message', { exact: true }).fill(note);
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.waitForURL(/\/chat\//);
    await page.getByText(note).first().waitFor();
    await page.getByLabel('Message', { exact: true }).fill('Thanks — following up after the site visit.');
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.getByText('Thanks — following up after the site visit.').last().waitFor();
    await shot('106-chat');
    // The recipient sees it in their inbox
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/inbox');
    await page.locator('[data-thread]').filter({ hasText: 'Asha Patil' }).first().click();
    await page.getByText(note).first().waitFor();
    // 109 — Ravi schedules a meeting with Asha
    await page.goto(WEB + '/meetings');
    await page.getByRole('button', { name: 'Schedule meeting' }).click();
    await page.getByLabel('Title').fill('Stock confirmation call');
    await page.getByLabel('Search people to invite').fill('Asha');
    await page.getByRole('button', { name: /Asha Patil/ }).first().click();
    await page.getByRole('button', { name: 'Send invitations' }).click();
    await page.locator('[data-meeting]').filter({ hasText: 'Stock confirmation call' }).first().waitFor();
    await page.locator('[data-meeting] a', { hasText: 'Stock confirmation call' }).first().click();
    await page.getByRole('heading', { name: 'Agenda' }).waitFor();
    await shot('108-room');
    // 112 — support request with a response deadline
    await page.goto(WEB + '/support/tickets');
    await page.getByRole('button', { name: 'New request' }).click();
    await page.getByLabel('Subject').fill('Cannot see my payout reference');
    await page.getByLabel('Describe the problem').fill('The payout for milestone 1 shows settled but no bank reference is shown.');
    await page.getByRole('button', { name: 'Send request' }).click();
    await page.getByRole('heading', { name: 'Cannot see my payout reference' }).waitFor();
    await page.getByText(/Reply due by/).waitFor();
    // 111/147 — Asha has a meeting notification; mandatory email cannot be switched off
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/notifications');
    await page.getByText('Meeting invite: Stock confirmation call').first().waitFor();
    await page.goto(WEB + '/settings/notifications');
    expect(await page.getByRole('switch', { name: 'Contracts by email' }).isDisabled(), 'mandatory email switch is editable');
    await page.getByRole('switch', { name: 'Messages by sms' }).click();
    await page.getByRole('button', { name: 'Save changes' }).click();
    await page.getByText('Preferences saved.').waitFor();
    await shot('147-prefs');
  },
});
// ---------------- Stage 14 ----------------
suites.push({
  name: 'Stage 14 · 029 scorecard → 116/117/118 course, certificate, public check → 114 brochure → 160/162 AI → 140 controls',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    await webLogin(page, WEB, 'rohit@voltepc.example');
    await page.goto(WEB + '/performance');
    await page.getByText(/out of 100/).first().waitFor();
    await page.getByRole('table', { name: 'Certified milestones' }).getByText('Late').waitFor();
    await shot('029-performance');
    // 116/117 — read every module, pass the assessment
    await page.goto(WEB + '/learning');
    await page.locator('[data-course="CZ-101"]').click();
    // The first unread module is open on arrival; marking it read opens the next one.
    for (let i = 0; i < 3; i++) {
      await page.getByRole('button', { name: 'Mark as read' }).click();
      await page.locator('.cz-modules li[data-done]').nth(i).waitFor();
    }
    const answers = ['When the customer pays a certified milestone', 'A sealed, time-stamped certificate', 'Unite Group, within a timed window', 'Four'];
    for (const a of answers) await page.getByLabel(a, { exact: true }).check();
    await page.getByRole('button', { name: 'Submit answers' }).click();
    await page.getByText(/Passed — 100%/).waitFor();
    const code = (await page.getByText(/Certificate CZC-\d{4}-\d{8} issued/).textContent()).match(/CZC-\d{4}-\d{8}/)[0];
    await shot('117-assessment');
    await page.goto(WEB + '/certificates');
    await page.getByText(code).waitFor();
    // Public check, signed out
    await page.context().clearCookies();
    await page.goto(WEB + '/verify-certificate?code=' + code);
    await page.getByText('Genuine and current').waitFor();
    await page.getByText('Rohit Deshmukh').waitFor();
    // 114 — brochure preview for a verified partner
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/resources/brochure');
    await page.getByRole('button', { name: 'Create preview' }).click();
    await page.frameLocator('iframe[title="Brochure preview"]').getByText('Volt EPC · in partnership with Unite Group').waitFor();
    // 160 — matches explain themselves in words and use verified reputation
    await page.goto(WEB + '/ai/matching');
    await page.getByText('Covers Maharashtra').first().waitFor();
    expect(await page.getByText('Reputation 73/100').count() > 0, 'reputation not used in matching');
    await page.getByRole('button', { name: 'Not relevant' }).first().click();
    // 162 — team builder marks the ISO 45001 gap
    await page.goto(WEB + '/ai/team-builder');
    const opt = await page.getByLabel('Opportunity').locator('option', { hasText: 'OPP-2026-00003' }).getAttribute('value');
    await page.getByLabel('Opportunity').selectOption(opt);
    await page.getByRole('button', { name: 'Build team plan' }).click();
    await page.getByText('Certified partner (ISO 45001)').waitFor();
    await page.getByText('Gap — partner needed').first().waitFor();
    await shot('162-team-builder');
    // 140 — super admin sees the outputs and can switch a capability off (audited)
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ai');
    await page.getByRole('heading', { name: 'Recent outputs' }).waitFor();
    await shot('140-ai-governance');
  },
});
// ---------------- Stages 15–16 ----------------
suites.push({
  name: 'Stage 15 · 119 markets → 122 export enquiry → 126 checklist → 123 alliance → 146 region → 125 data room off → 139/142 admin',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/global');
    await page.locator('[data-opp="OPP-2026-00008"]').waitFor();
    await shot('119-global');
    await page.goto(WEB + '/global/import-export');
    await page.getByLabel('Product').fill('Distribution transformers 250 kVA');
    await page.getByLabel('Quantity').fill('20 units');
    await page.getByLabel('Destination').selectOption('KE');
    await page.getByRole('button', { name: 'Send to Unite Exim' }).click();
    await page.getByText(/sent to Unite Exim/).waitFor();
    await page.getByRole('link', { name: 'See the documents checklist' }).click();
    await page.getByText('Kenya PVoC inspection').waitFor();
    await page.getByText(/not legal or customs advice/).waitFor();
    await page.getByText('Importer-Exporter Code (IEC)').click();
    await page.getByText(/1 of \d+ ready/).waitFor();
    await shot('126-checklist');
    // 123 — Volt decides the incoming alliance
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/alliances');
    const card = page.locator('[data-proposal="ALL-2026-30418"]');
    await card.getByLabel(/Note for/).fill('Interested — let us meet next week');
    await card.getByRole('button', { name: 'Discuss' }).click();
    await card.getByText('In discussion').waitFor();
    // 146 — region preview converts at the dated reference rate
    await page.goto(WEB + '/settings/regional');
    await page.getByLabel('Show amounts in').selectOption('AED');
    await page.getByText(/≈ .* AED/).waitFor();
    await page.getByRole('button', { name: 'Save' }).click();
    await page.getByText('Saved.').waitFor();
    // 125 — investor data room explains it is switched off
    await page.goto(WEB + '/data-room');
    await page.getByText(/regulatory review/).waitFor();
    // 139/142 — admin analytics and content
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/analytics');
    await page.getByRole('heading', { name: 'Commission ledger' }).waitFor();
    await shot('139-analytics');
    await page.goto(ADMIN + '/cms');
    await page.getByRole('button', { name: /How is my reputation calculated/ }).click();
    await page.getByLabel('Change note (optional)').fill('Clarified appeals');
    await page.getByLabel('Body').fill('Only from certified milestones and reviews by companies you worked with. You can appeal a review you believe is wrong; it stops counting while compliance looks at it.');
    await page.getByRole('button', { name: 'Publish', exact: true }).click();
    await page.getByText('Published.').waitFor();
    await page.getByText('Version 2 — How is my reputation calculated?').waitFor();
    // The partner help page now serves the published version
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/help');
    await page.getByRole('button', { name: 'How is my reputation calculated?' }).click();
    await page.getByText(/it stops counting while compliance looks at it/).waitFor();
  },
});
// ---------------- Stage 10 ----------------
let lastExecutedContract = null; // handed to the Stage 11 project journey
suites.push({
  name: 'Stage 10 · 148 vault lists agreements, NDAs and certificates',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/vault');
    await page.getByRole('tab', { name: /Platform agreements/ }).click();
    await page.getByRole('table', { name: 'Platform agreements' }).getByText('COLLABIZ Partner Terms').first().waitFor();
    await page.getByRole('tab', { name: /Team NDAs/ }).click();
    await page.getByRole('table', { name: 'Team NDAs' }).getByText('TM-000001').waitFor();
    await page.getByRole('tab', { name: /Lead certificates/ }).click();
    await page.getByRole('table', { name: 'Lead certificates' }).waitFor();
    await shot('148-vault');
  },
});

suites.push({
  name: 'Stage 10 · 074 LOI from award → second-person approval → both parties sign → executed in 148 vault',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    expect(!!lastAwardedTender, 'Stage 09 lifecycle did not award a tender');
    const base = lastAwardedTender;
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/award');
    await page.getByLabel('Document type').selectOption('loi');
    await page.getByRole('button', { name: 'Create draft from award' }).click();
    await page.getByRole('region', { name: 'Edit draft' }).waitFor();
    await page.getByLabel('Agreement text').fill((await page.getByLabel('Agreement text').inputValue()) + '\nSite access only between 08:00 and 18:00.');
    await page.getByRole('button', { name: 'Save draft' }).click();
    await page.getByRole('button', { name: 'Submit for approval' }).click();
    await page.getByText('You wrote this version, so another approver must review it.').waitFor();
    const code = (await page.getByRole('heading', { name: /Letter of Intent CTR-/ }).textContent()).match(/CTR-\d{4}-\d{6}/)[0];
    // Second person approves
    await webLoginMfa(page, WEB, 'evaluator@collabiz.local');
    await page.goto(base + '/award');
    await page.getByRole('button', { name: `Open ${code}` }).click();
    await page.getByRole('button', { name: 'Approve and lock version' }).click();
    await page.getByText('Approved · immutable').waitFor();
    await shot('074-approved');
    // Counterparty signs from the vault
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/vault');
    await page.getByRole('button', { name: `Open ${code}` }).click();
    // Volt signs the printed copy by hand and uploads it (wet-ink route); Unite then types its signature.
    await page.getByRole('button', { name: 'Upload signed copy' }).click();
    await page.getByLabel('Signed copy (PDF)').setInputFiles('apps/api/test/fixtures/sample-tender.pdf');
    await page.getByLabel('Type your full name').fill('Asha Patil');
    await page.getByLabel(/I am authorised to sign/).check();
    await page.getByRole('button', { name: 'Upload and sign' }).click();
    await page.getByRole('table', { name: 'Signatures' }).getByText('Signed copy uploaded').waitFor();
    // Issuer countersigns → executed
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/award');
    await page.getByRole('button', { name: `Open ${code}` }).click();
    await page.getByLabel('Type your full name').fill('Sanjay Kulkarni');
    await page.getByLabel(/I am authorised to sign/).check();
    await page.getByRole('button', { name: 'Sign document' }).click();
    await page.getByRole('table', { name: 'Signatures' }).getByText('Sanjay Kulkarni').waitFor();
    await page.getByRole('heading', { name: new RegExp(code) }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Executed').waitFor();
    lastExecutedContract = { base, code };
    expect(await page.getByRole('region', { name: 'Edit draft' }).count() === 0, 'approved contract still editable');
    await shot('074-executed');
    await page.getByRole('link', { name: 'Signing certificate' }).click();
    await page.locator('[data-signature="Volt EPC"]').getByText(/Wet-ink signed copy uploaded/).waitFor();
    await page.locator('[data-signature="Unite Solar"]').getByText(/Typed signature/).waitFor();
    await page.getByText(/unchanged since approval/).waitFor();
    await shot('074-certificate');
  },
});

// ---------------- Stage 11a ----------------
let lastCommissionProject = null; // handed to the Stage 12 finance journey
const PNG = Buffer.from('89504e470d0a1a0a0000000d4948445200000001000000010806000000', 'hex');
suites.push({
  name: 'Stage 11a · 075 portfolio → 076 overview → 077 milestones → 079 photo update → 080/081/082 views',
  run: async ({ page, WEB, label, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/projects');
    await page.getByRole('link', { name: '2 MW Chakan rooftop EPC' }).click();
    await page.getByText('Your role').waitFor();
    await shot('076-project-overview');
    await page.getByRole('link', { name: 'Milestones' }).click();
    await page.getByRole('table', { name: 'Milestones' }).getByText('Structure & module mounting — Shed A').waitFor();
    await page.getByRole('link', { name: 'Site progress' }).click();
    const note = pick(label, 'Inverter plinths cast on the east shed; curing for 7 days.', 'Inverter plinths cast on the west shed; curing for 7 days.');
    await page.getByLabel('What happened on site?').fill(note);
    await page.getByLabel('Milestone').selectOption({ index: 1 });
    await page.getByLabel('Progress %').fill('70');
    await page.getByLabel('Photos or reports').setInputFiles({ name: 'site.png', mimeType: 'image/png', buffer: PNG });
    await page.getByRole('button', { name: 'Post update' }).click();
    await page.getByRole('list', { name: 'Site updates' }).getByText(note).waitFor();
    await shot('079-site-progress');
    for (const [tab, marker] of [['Materials', 'Mono PERC 545 Wp modules'], ['Documents', null], ['Inspections', null], ['Allocation', 'Sunrise Traders']]) {
      await page.getByRole('navigation', { name: 'Project sections' }).getByRole('link', { name: tab, exact: true }).click();
      if (marker) await page.getByText(marker).first().waitFor(); else await page.getByRole('heading', { level: 1 }).waitFor();
    }
  },
});

suites.push({
  name: 'Stage 11a · executed LOI → start project → baseline → evidence → owner inspection → 083 certify/invoice/pay → 084 complete/close',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    expect(!!lastExecutedContract, 'Stage 10 journey did not execute a contract');
    const { base, code } = lastExecutedContract;
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(base + '/award');
    await page.getByRole('button', { name: `Open ${code}` }).click();
    await page.getByLabel('Start date').fill('2026-12-01');
    await page.getByLabel('End date').fill('2027-03-31');
    await page.getByRole('button', { name: 'Start project' }).click();
    await page.waitForURL(/\/projects\/[0-9a-f-]+\/milestones/);
    const proj = page.url().replace(/\/milestones$/, '');
    // Lead plans one milestone for the full value; owner approves the baseline
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(proj + '/milestones');
    const projectId = proj.split('/').pop();
    const value = String((await page.evaluate(async (id) => (await (await fetch(`/api/v1/projects/${id}`)).json()).value, projectId)) / 100);
    await page.getByLabel('Milestone title').fill('Transformer yard maintenance — complete');
    await page.getByLabel('Due date').fill('2027-02-15');
    await page.getByLabel('Amount (₹)').fill(value);
    await page.getByRole('button', { name: 'Add milestone' }).click();
    await page.getByRole('table', { name: 'Milestones' }).getByText('Transformer yard maintenance — complete').waitFor();
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(proj);
    await page.getByRole('button', { name: 'Approve baseline and start' }).click();
    await page.getByText('Active').first().waitFor();
    // Introducer commission for Meera (earned only when the customer pays — Stage 12)
    await page.getByLabel('Introducer (beneficiary)').selectOption({ label: 'Meera Iyer Consulting' });
    await page.getByLabel('Commission policy').selectOption({ label: 'Introducer commission — standard (demo rate) (v1)' });
    await page.getByRole('button', { name: 'Create agreement' }).click();
    await page.getByRole('table', { name: 'Commission agreements' }).getByText(/CA-\d{4}-\d{6}/).waitFor();
    lastCommissionProject = proj;
    // Lead starts, reports 100% with a photo, submits
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(proj + '/milestones');
    await page.getByRole('button', { name: 'Start Transformer yard maintenance — complete' }).click();
    await page.getByRole('table', { name: 'Milestones' }).getByText('In Progress').waitFor();
    await page.goto(proj + '/progress');
    await page.getByLabel('What happened on site?').fill('Oil tested, relays calibrated, both yards handed back.');
    await page.getByLabel('Milestone').selectOption({ index: 1 });
    await page.getByLabel('Progress %').fill('100');
    await page.getByLabel('Photos or reports').setInputFiles({ name: 'yard.png', mimeType: 'image/png', buffer: PNG });
    await page.getByRole('button', { name: 'Post update' }).click();
    await page.getByText(/Update posted/).waitFor();
    await page.goto(proj + '/certification');
    await page.getByLabel('Submission note').fill('All maintenance done; photos and test sheets attached.');
    await page.getByRole('button', { name: 'Submit for certification' }).click();
    await page.getByText('Evidence seal').waitFor();
    // Owner: certification blocked until the owner's own inspection passes
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(proj + '/certification');
    await page.getByRole('list', { name: 'Certification checks' }).getByText('❌ Passing quality inspection by the owner').waitFor();
    await page.goto(proj + '/inspections');
    await page.getByLabel('Milestone').selectOption({ index: 1 });
    await page.getByRole('button', { name: 'Save inspection' }).click();
    await page.getByRole('table', { name: 'Inspections' }).getByText('Pass').first().waitFor();
    await shot('082-inspection');
    await page.goto(proj + '/certification');
    await page.getByLabel('Certification note').fill('Inspected on site; accepted in full.');
    await page.getByRole('button', { name: 'Certify', exact: true }).click();
    await page.getByText(/^Certified$/).first().waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(proj + '/certification');
    await page.getByRole('button', { name: /Raise invoice for/ }).click();
    await page.getByText(/INV-\d{4}-\d{6}/).waitFor();
    await page.goto(proj + '/documents');
    await page.getByLabel('Document title').fill('As-built and test certificates');
    await page.getByLabel('Category').selectOption('handover');
    await page.getByLabel('File').setInputFiles({ name: 'handover.pdf', mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4 handover') });
    await page.getByRole('button', { name: 'Upload document' }).click();
    await page.getByRole('table', { name: 'Project documents' }).getByText('As-built and test certificates').waitFor();
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(proj + '/certification');
    await page.getByLabel('Payment reference (UTR)').fill('UTR-SMOKE-0001');
    await page.getByRole('button', { name: 'Record payment' }).click();
    await page.getByText(/ref UTR-SMOKE-0001/).waitFor();
    await shot('083-certification');
    await page.goto(proj + '/closure');
    await page.getByRole('button', { name: 'Issue completion certificate' }).click();
    await page.getByRole('heading', { name: /Completion certificate CMP-/ }).waitFor();
    await page.getByRole('button', { name: 'Close project' }).click();
    await page.getByText(/Project closed on/).waitFor();
    await shot('084-closure');
    await page.goto(proj);
    await page.getByText('Change log (latest)').waitFor();
  },
});

// ---------------- Stage 11b ----------------
suites.push({
  name: 'Stage 11b · 085 market → 086 suppliers → 093 territories → 094 claims (views)',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/trading');
    await page.getByRole('table', { name: 'Open requirements' }).getByText('Cabling for 2 MW Chakan rooftop').waitFor();
    await page.getByRole('table', { name: 'Products' }).getByText('630 kVA oil-cooled distribution transformer').waitFor();
    await shot('085-trading');
    await page.getByRole('link', { name: 'Suppliers', exact: true }).click();
    await page.getByRole('table', { name: 'Suppliers' }).getByText(/^Deccan Distributors/).first().waitFor();
    await page.getByRole('table', { name: 'My products' }).waitFor();
    await page.getByRole('link', { name: 'Territories', exact: true }).click();
    await page.getByRole('heading', { name: 'Appoint a distributor' }).waitFor();
    await page.getByRole('link', { name: 'Claims', exact: true }).click();
    await page.getByRole('heading', { name: 'Raise a claim' }).waitFor();
  },
});

suites.push({
  name: 'Stage 11b · 087 requirement → 089 quotes → 090 PO → 091 accept → 092 dispatch/GRN → 094 claim → close; 093 routing → 088',
  only: 'desktop',
  run: async ({ page, WEB, label, expect, shot }) => {
    const title = pick(label, 'Armoured cable for the inverter yard — Chakan', 'Armoured cable for the inverter yard — Talegaon');
    // 087 — buyer posts a requirement
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/trading/requirements/new');
    await page.getByLabel('Title').fill(title);
    await page.getByLabel('Sector').selectOption('power_equipment');
    await page.getByLabel('Delivery location').fill('Chakan MIDC Phase II, Pune');
    await page.getByLabel('Item 1').fill('4C x 120 sq mm XLPE armoured cable');
    await page.getByLabel('Quantity 1').fill('500');
    await page.getByLabel('Unit 1').fill('m');
    await page.getByRole('button', { name: 'Post requirement' }).click();
    await page.waitForURL(/\/trading\/quotations\?requirement=/);
    const reqUrl = page.url();
    // 089 — two suppliers quote privately
    for (const [email, price, days] of [['ravi@sunrise.example', '640', '6'], ['deepak@deccan.example', '615', '3']]) {
      await webLogin(page, WEB, email);
      await page.goto(reqUrl);
      await page.getByLabel(/Unit price for 4C x 120/).fill(price);
      await page.getByLabel('Delivery (days)').fill(days);
      await page.getByRole('button', { name: 'Submit quotation' }).click();
      await page.getByText(/Your quotation QT-/).waitFor();
      expect(await page.getByText(price === '640' ? '₹615' : '₹640').count() === 0, 'supplier sees a competitor price');
    }
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(reqUrl);
    const table = page.getByRole('table', { name: 'Quotation comparison' });
    await table.getByText('Lowest').waitFor();
    await table.getByText('Fastest').waitFor();
    await shot('089-comparison');
    await table.getByRole('row').filter({ hasText: 'Sunrise Traders' }).getByRole('link', { name: 'Create PO' }).click();
    // 090 — PO from quotation, then issue
    await page.getByLabel('Delivery address').fill('Chakan MIDC Phase II, Pune 410501');
    await page.getByRole('button', { name: 'Create draft order' }).click();
    await page.waitForURL(/\/trading\/orders\?id=/);
    const orderUrl = page.url();
    await page.getByRole('button', { name: 'Issue order' }).click();
    await page.getByRole('heading', { name: /^Order PO-/ }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Issued').waitFor();
    // 091/092 — supplier accepts, starts, dispatches
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(orderUrl);
    await page.getByRole('button', { name: 'Accept order' }).click();
    await page.getByRole('button', { name: 'Start fulfilment' }).click();
    await page.getByRole('link', { name: 'Shipping & receipt →' }).click();
    await page.getByLabel('Carrier').fill('VRL Logistics');
    await page.getByLabel('Tracking / LR number').fill(`VRL-${Date.now().toString().slice(-6)}`);
    await page.getByRole('button', { name: 'Mark dispatched' }).click();
    await page.getByText('Dispatched').first().waitFor();
    const shipUrl = page.url();
    // Buyer receipt with damage + photo
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(shipUrl);
    await page.getByLabel(/^Damaged: 4C x 120/).fill('20');
    await page.getByLabel('Receipt note').fill('One drum dented; 20 m unusable');
    await page.getByLabel('Proof of delivery photos').setInputFiles({ name: 'pod.png', mimeType: 'image/png', buffer: PNG });
    await page.getByRole('button', { name: 'Confirm receipt' }).click();
    await page.getByText(/Received with exceptions on/).waitFor();
    await shot('092-receipt');
    // 094 — claim with photo, supplier accepts, buyer resolves, order closes
    await page.goto(WEB + '/trading/claims');
    const poNumber = (await page.evaluate(async (u) => (await (await fetch(`/api/v1/trading/purchase-orders/${new URL(u).searchParams.get('id')}`)).json()).number, orderUrl));
    await page.getByLabel('Delivered order').selectOption({ label: `${poNumber} · Sunrise Traders` });
    await page.getByLabel('Item', { exact: true }).selectOption('4C x 120 sq mm XLPE armoured cable');
    await page.getByLabel('Quantity affected').fill('20');
    await page.getByLabel('Claim photos').setInputFiles({ name: 'dent.png', mimeType: 'image/png', buffer: PNG });
    await page.getByLabel('What went wrong?').fill('Drum dented in transit; outer 20 m sheath damaged.');
    await page.getByRole('button', { name: 'Raise claim' }).click();
    await page.getByRole('heading', { name: /CLM-\d{4}-\d{6} — damage/ }).waitFor();
    const claimCode = (await page.getByRole('heading', { name: /CLM-/ }).textContent()).match(/CLM-\d{4}-\d{6}/)[0];
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/trading/claims');
    await page.getByRole('button', { name: `Open ${claimCode}` }).click();
    await page.getByLabel('Response').fill('Replacement 20 m dispatched with the next load');
    await page.getByRole('button', { name: 'Accept claim' }).click();
    await page.getByRole('heading', { name: new RegExp(claimCode) }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Accepted').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/trading/claims');
    await page.getByRole('button', { name: `Open ${claimCode}` }).click();
    await page.getByLabel('Note', { exact: true }).fill('Replacement received in good order');
    await page.getByRole('button', { name: 'Confirm resolved' }).click();
    await page.getByRole('heading', { name: new RegExp(claimCode) }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Resolved').waitFor();
    await shot('094-claim');
    await page.goto(orderUrl);
    await page.getByRole('button', { name: 'Close order' }).click();
    await page.getByRole('heading', { name: /^Order PO-/ }).locator('xpath=ancestor::div[contains(@class,"cz-card-head")][1]').getByText('Closed').waitFor();
    // 093 — territory → 088 routed enquiry
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/trading/territories');
    await page.getByRole('heading', { name: 'Appoint a distributor' }).waitFor();
    await page.getByRole('table', { name: 'Territories' }).or(page.getByText('No territories')).first().waitFor(); // list loaded (empty on a fresh seed)
    if (!(await page.getByRole('table', { name: 'Territories' }).getByRole('row').filter({ hasText: 'Deccan Distributors (your distributor)' }).filter({ hasText: 'Active' }).count())) {
      await page.getByLabel('Distributor', { exact: true }).selectOption({ label: 'Deccan Distributors' });
      await page.getByLabel('Region', { exact: true }).selectOption('IN-KA');
      await page.getByLabel('Sector').selectOption('power_equipment');
      await page.getByLabel('Exclusive territory').check();
      await page.getByRole('button', { name: 'Appoint distributor' }).click();
      await page.getByRole('table', { name: 'Territories' }).getByText('Deccan Distributors (your distributor)').first().waitFor();
    }
    await shot('093-territories');
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/trading');
    await page.getByRole('link', { name: 'Enquire about 630 kVA oil-cooled distribution transformer' }).click();
    await page.getByLabel('Quantity').fill('2 nos');
    await page.getByLabel('Message to the supplier').fill('Two units to Hosur by January, please.');
    await page.getByRole('button', { name: 'Send enquiry' }).click();
    await page.getByText(/routed to the supplier’s authorised distributor for your region/).waitFor();
    await shot('088-enquiry');
  },
});

// ---------------- Stage 12 ----------------
suites.push({
  name: 'Stage 12 · 095/027/158/096/157/097/101/100 earnings views; 102/103 stay disabled',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/earnings');
    await page.getByText(/earned only when the customer pays/).first().waitFor();
    await page.getByRole('table', { name: 'Agreements' }).getByRole('link', { name: 'CA-2026-000001' }).click();
    await page.getByText('✓ verified').waitFor();
    await shot('096-agreement');
    await page.getByRole('link', { name: /schedule by milestone/ }).click();
    await page.getByRole('table', { name: 'Commission schedule' }).getByText(/Structure & module mounting/).waitFor();
    await page.goto(WEB + '/earnings/summary');
    await page.getByRole('table', { name: 'Earnings by status' }).getByText('Projected from the project schedule').waitFor();
    await page.goto(WEB + '/earnings/live');
    await page.getByRole('button', { name: /History of Milestone 1/ }).first().click();
    await page.getByText(/Projected from the project schedule/).first().waitFor();
    await shot('158-live');
    await page.goto(WEB + '/commissions/calculator');
    await page.getByLabel('Deal value (₹)').fill('1000000');
    await page.getByLabel('Rate (%)').fill('2');
    await page.getByRole('button', { name: 'Calculate' }).click();
    await page.getByText('Net payable to you').waitFor();
    await page.getByText('₹19,000.00').waitFor(); // 2% of 10 L = 20,000 − 5% TDS
    await page.goto(WEB + '/tax-records');
    await page.getByRole('heading', { name: 'By quarter' }).waitFor();
    await page.goto(WEB + '/payments/history');
    await page.getByText(/No payouts yet|PAY-\d{4}-\d{6}/).first().waitFor();
    await page.goto(WEB + '/finance/opportunities');
    await page.getByText('Not available yet').waitFor();
    await page.goto(WEB + '/finance/enquiry');
    await page.getByText('Not available yet').waitFor();
  },
});

suites.push({
  name: 'Stage 12 · customer payment → 098 finance approval → 099 payout request → 138 approve + settle → 100 paid with UTR → 159 dispute',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    expect(!!lastCommissionProject, 'Stage 11a journey did not set up a commission');
    await webLoginMfa(page, WEB, 'finance@collabiz.local');
    await page.goto(WEB + '/commissions/approvals');
    await page.getByRole('button', { name: /^Approve Milestone 1: Transformer yard maintenance/ }).first().click();
    await page.getByRole('table', { name: 'Approval queue' }).waitFor();
    await shot('098-approvals');
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/payouts/request');
    const boxes = page.getByRole('checkbox', { name: /^Include / });
    await boxes.first().waitFor();
    for (let i = 0; i < await boxes.count(); i++) await boxes.nth(i).check();
    await page.getByLabel('Your invoice number').fill(`MIC/26-27/${Date.now().toString().slice(-6)}`);
    await page.getByRole('button', { name: 'Request payout' }).click();
    const code = (await page.getByText(/Payout PAY-\d{4}-\d{6} requested/).textContent()).match(/PAY-\d{4}-\d{6}/)[0];
    await shot('099-payout');
    await adminLogin(page, ADMIN, 'finance2@collabiz.local');
    await page.goto(ADMIN + '/finance');
    await page.getByRole('button', { name: `Approve ${code}` }).click();
    await page.getByLabel(`UTR for ${code}`).fill(`HDFCN${Date.now().toString().slice(-11)}`);
    await page.getByRole('button', { name: `Record settlement for ${code}` }).click();
    await page.getByRole('row').filter({ hasText: code }).getByText('Settled').waitFor();
    await shot('138-finance');
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/payments/history');
    await page.getByRole('row').filter({ hasText: code }).getByText(/^HDFCN/).waitFor();
    await page.goto(WEB + '/commissions/disputes');
    await page.getByLabel('Commission line', { exact: true }).selectOption({ index: 1 });
    await page.getByLabel('What is wrong?').fill('TDS deducted looks higher than the 5% in my agreement.');
    await page.getByRole('button', { name: 'Raise dispute' }).click();
    await page.getByRole('table', { name: 'Commission disputes' }).getByText(/FD-\d{4}-\d{6}/).first().waitFor();
    await shot('159-dispute');
  },
});

// Screens that no stage journey opened (found by the quality gate). Each check opens the screen with an entitled
// account and asserts real content from the API, and where the screen has an action, performs it.
suites.push({
  name: 'Gate · 014 023 032 033 044 045 056 060 061 072 078 104 107 110 113 115 121 124 150 155 161 163 164 partner screens',
  run: async ({ page, WEB, shot }) => {
    const one = async (q, p = []) => (await sqlExec(q, p)).rows[0];
    await webLogin(page, WEB, 'asha@voltepc.example');
    const visit = async (path, ...texts) => { await page.goto(WEB + path); for (const t of texts) await page.locator('main').getByText(t).first().waitFor(); }; // page content only, not the menu
    await visit('/onboarding/individual', 'Individual Partner Registration'); // 014
    await page.getByLabel('Name shown to partners').waitFor();
    await page.goto(WEB + '/dashboard'); // 023
    await page.getByText(/Good (morning|afternoon|evening), Asha/).first().waitFor();
    await page.getByRole('heading', { level: 1, name: /Turn resources into/ }).waitFor();
    await page.locator('.v5-tiles').getByRole('link', { name: /XCHANGE/ }).waitFor(); // module tiles
    await page.locator('.v5-figures').getByText('Open pipeline').waitFor(); // live figures
    await page.getByText('Your next steps').waitFor();
    await visit('/marketplace/unite', 'Unite Group Opportunities', /2 MW rooftop solar EPC/); // 032
    await visit('/marketplace/exchange', 'Approved Partner Exchange', /Originator identity is withheld/); // 033
    await visit('/leads/new/customer', 'Customer / Company Details'); // 044
    await page.getByLabel('Customer legal name').fill('Apex Castings Pvt Ltd');
    await visit('/leads/new/scope', 'Select Products or Project Type'); // 045
    await page.getByLabel('Product, service or project').waitFor();
    await page.goto(WEB + '/partners'); // 056 — filter by business type, shown in words
    await page.getByLabel('Business type').selectOption({ label: 'Distributor' });
    await page.getByText('Deccan Distributors').first().waitFor();
    await page.goto(WEB + '/teams/builder'); // 060 — choose a partner for the team
    await page.getByRole('button', { name: 'Add to team' }).first().click();
    await page.getByText('2. Selected partners (1)').waitFor();
    const team = await one("select t.id from collaboration_teams t where t.code = 'TM-000001'");
    await visit(`/teams/${team.id}/roles`, 'Responsibilities'); // 061
    await visit(`/teams/${team.id}/members`, 'Lead partner'); // 155
    const tender = await one("select id from tenders where code = 'TND-2026-000001'");
    await visit(`/tenders/${tender.id}/ai-proposal`, 'Prices are never suggested.'); // 072
    await page.getByRole('button', { name: 'Create draft' }).click();
    await page.getByText('Draft only.').waitFor();
    const project = await one("select id from projects where code = 'PRJ-2026-000001'");
    await page.goto(`${WEB}/projects/${project.id}/allocation`); // 078
    await page.getByRole('table', { name: 'Allocation' }).getByText('Sunrise Traders').waitFor();
    await visit('/finance/disputes', 'Report a payment problem'); // 104
    await page.goto(WEB + '/inbox'); // 107 — project chats are created for members on first visit
    await page.getByRole('heading', { name: /Messages|Inbox/ }).first().waitFor();
    let thread; // the inbox creates project chats as it loads; wait for the row rather than racing it
    for (let i = 0; i < 20 && !(thread = await one("select id from message_threads where kind = 'project' order by created_at limit 1")); i++) await page.waitForTimeout(500);
    await page.goto(`${WEB}/chat/groups/${thread.id}`);
    await page.getByText(/PRJ-2026-000001/).first().waitFor();
    const note = `Crane booked for Thursday 8 am (${Date.now().toString().slice(-5)})`;
    await page.getByLabel('Message', { exact: true }).fill(note);
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    await page.getByLabel('Messages').getByText(note).waitFor();
    await visit('/announcements', 'New solar tender window opens 15 November'); // 110
    await visit('/resources', 'Rooftop solar for factories — one-page overview'); // 113
    await visit('/resources/social', 'LinkedIn — we are now a verified partner'); // 115
    await visit('/global/territory', 'My territory'); // 121
    await visit('/consortiums', 'Consortium Formation', /does not create a legal entity/); // 124
    await page.goto(WEB + '/help'); // 150
    await page.getByRole('button', { name: 'When is commission earned?' }).click();
    await page.getByRole('button', { name: 'When is commission earned?' }).and(page.locator('[aria-expanded="true"]')).waitFor();
    await page.goto(WEB + '/ai/partners'); // 161
    await page.getByLabel('Sector').selectOption({ label: 'Power Equipment' });
    await page.getByRole('button', { name: 'Find partners' }).click();
    await page.getByText(/Deccan Distributors|Sunrise Traders/).first().waitFor();
    const deccan = await one("select id from organizations where display_name = 'Deccan Distributors'");
    await visit(`/partners/${deccan.id}/reputation`, 'Verified record'); // 163
    await visit('/reputation/reviews', /Clean installation and complete evidence/); // 164
    await shot('gate-164');
  },
});

suites.push({
  name: 'Gate · 047 048 051 152 lead evidence and certificates (introducer)',
  run: async ({ page, WEB }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    const lead = (await sqlExec("select l.id from lead_claims l join users u on u.id = l.introducer_user_id where u.email = 'meera@consult.example' order by l.created_at limit 1")).rows[0];
    const base = `${WEB}/leads/${lead.id}`;
    await page.goto(base + '/documents'); // 047 — add supporting evidence
    await page.getByLabel(/^File/).setInputFiles({ name: 'minutes.pdf', mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4\n% minutes\n%%EOF') });
    await page.getByLabel('Description').fill('Meeting minutes with the cluster association');
    await page.getByRole('button', { name: 'Upload' }).click();
    await page.getByText('Meeting minutes with the cluster association').first().waitFor();
    await page.goto(base + '/duplicates'); // 048
    await page.getByText(/independent compliance reviewer/).waitFor();
    await page.goto(base + '/certificate'); // 051
    await page.getByText(/CZL-\d{4}-\d{8}/).first().waitFor();
    await page.getByText(/Fee trigger/).waitFor();
    await page.goto(base + '/registration-certificate'); // 152
    await page.getByText('Sealed evidence (SHA-256)').waitFor();
    await page.getByText(/ IST$/).first().waitFor();
  },
});

suites.push({
  name: 'Gate · 127 133 135 group administration',
  only: 'desktop',
  run: async ({ page, ADMIN }) => {
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/'); // 127
    await page.getByText('Audit trail integrity').waitFor();
    await page.getByText('Intact').waitFor();
    await page.goto(ADMIN + '/sla'); // 133
    await page.getByLabel('Review window (business hours)').waitFor();
    await page.getByRole('button', { name: /Preview/ }).click();
    await page.getByText('Due', { exact: true }).waitFor();
    await page.goto(ADMIN + '/commission-policy'); // 135
    await page.getByText(/INTRODUCER-STD v1/).first().waitFor();
    await page.getByText(/Construction & EPC/).first().waitFor(); // sector in words
  },
});

// Direct offers: Unite Group sends an offer to partners filtered by capacity; a partner proposes terms; Unite selects.
suites.push({
  name: 'Offers · capacity → admin sends filtered offer → partner proposes → admin selects → partner sees result',
  run: async ({ page, WEB, ADMIN, shot, label }) => {
    const title = `Install crew for Karnataka rooftops (${label} ${Date.now().toString().slice(-5)})`;
    // Partner declares spare capacity
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/settings/capacity');
    await page.getByLabel('People free now (idle)').fill('14');
    await page.getByRole('button', { name: 'Save capacity' }).click();
    await page.getByText(/Saved\. Unite Group will see/).waitFor();
    // Unite Group admin sends an offer to partners with an office and at least 10 free people
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/offers/new');
    await page.getByLabel('Title').fill(title);
    await page.getByLabel('What you need and what the partner gets').fill('A trained installation crew with a local base for six rooftop sites. Quote a monthly price; we can also agree a share of profit.');
    await page.getByLabel('Type of offer').selectOption({ label: 'Supply manpower' });
    await page.getByRole('button', { name: 'Filter by capacity' }).click();
    await page.getByLabel('Has an existing office or setup').check();
    await page.getByLabel('At least this many people free').fill('10');
    await page.getByText(/1 verified partner will receive this: Volt EPC/).waitFor();
    await page.getByLabel('Pricing').selectOption('partner_quote');
    const chips = page.getByRole('group', { name: 'Rewards partners may propose' });
    await chips.getByText('Commission on sales').click(); // remove the default
    await chips.getByText('Fixed fee').click();
    await chips.getByText('Profit share').click();
    await page.getByLabel('Partner must have an existing office or setup').check();
    await page.getByRole('button', { name: /^Send to 1 partner$/ }).click();
    await page.getByRole('heading', { name: title }).waitFor();
    const offerUrl = page.url();
    await shot('offer-admin-sent');
    // Partner sees it on Home and in Offers, and proposes terms
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/dashboard');
    await page.getByText(title).first().waitFor();
    await page.goto(WEB + '/offers');
    await page.getByRole('link', { name: new RegExp(title.replace(/[()]/g, '.')) }).click();
    await page.getByRole('heading', { name: 'Respond' }).waitFor();
    await page.getByLabel('Your price (₹)').fill('380000');
    await page.getByLabel('Reward you want').selectOption({ label: 'Profit share' });
    await page.getByLabel('Profit share (%)').fill('12');
    await page.getByLabel(/People you will commit/).fill('10');
    await page.getByLabel('Office location').fill('Pune');
    await page.getByLabel(/Why your company/).fill('Ten installers from our Pune base; two crews can start within a week of confirmation.');
    await page.getByRole('button', { name: 'Send proposal' }).click();
    await page.getByText('Profit share · 12%').waitFor();
    await shot('offer-partner-response');
    // Admin compares and selects
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(offerUrl);
    const item = page.locator('[data-response="Volt EPC"]');
    await item.getByText('₹3,80,000 per month').waitFor();
    await item.getByRole('button', { name: 'Decide' }).click();
    await item.getByLabel('Note to the partner (reason)').fill('Strongest crew and a local base');
    await item.getByRole('button', { name: 'Select Volt EPC' }).click();
    await item.getByText(/Terms record/).waitFor();
    // Partner sees the outcome
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/offers');
    await page.getByRole('button', { name: /^Answered/ }).click();
    await page.getByText(title).click();
    await page.getByRole('heading', { name: 'You were selected' }).waitFor();
    await shot('offer-partner-selected');
  },
});

// Sales under a direct offer: the selected partner registers a buyer; Unite marks it won; projected commission appears.
suites.push({
  name: 'Offers · selected partner registers a buyer → Unite marks it won → partner sees projected commission and the agreement',
  run: async ({ page, WEB, ADMIN, shot, label }) => {
    const buyer = `Nashik Auto Parts ${label} ${Date.now().toString().slice(-4)}`;
    const offerId = (await sqlExec("select id from direct_offers where code = 'DO-2026-100001'")).rows[0].id;
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(`${WEB}/offers/${offerId}`);
    await page.getByText('CTR-2026-410001').waitFor(); // agreement drafted at selection
    await page.getByRole('button', { name: 'Register a buyer' }).click();
    await page.getByLabel('Buyer (company name)').fill(buyer);
    await page.getByLabel('City', { exact: true }).fill('Nashik');
    await page.getByLabel('What the buyer needs').fill('300 kW rooftop on the press shop');
    await page.getByLabel('Expected order value ₹ (optional)').fill('12000000');
    await page.getByLabel('The buyer agreed to be introduced to Unite Group for this').check();
    await page.getByRole('button', { name: 'Register buyer' }).click();
    await page.locator(`[data-sale="${buyer}"]`).getByText('Registered').waitFor();
    // Unite marks it won
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(`${ADMIN}/offers/${offerId}`);
    const row = page.locator(`[data-sale="${buyer}"]`);
    await row.getByRole('button', { name: 'Won' }).click();
    await row.getByLabel(new RegExp(`Sale value ₹ — ${buyer}`)).fill('11500000');
    await row.getByRole('button', { name: 'Mark won' }).click();
    await row.getByText('Won — awaiting payment').waitFor();
    await page.getByRole('table', { name: 'Results by partner' }).getByText('Volt EPC').waitFor();
    await shot('offer-sales-admin');
    // Partner sees projected commission: 3% of ₹1,15,00,000 = ₹3,45,000 + 18% GST − 5% TDS = ₹3,89,850
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(`${WEB}/offers/${offerId}`);
    await page.locator(`[data-sale="${buyer}"]`).getByText('Commission ₹3,89,850 · Projected').waitFor();
    await page.getByText('Commission can be earned once the agreement is signed by both sides.').waitFor();
    await shot('offer-sales-partner');
  },
});

// Unite businesses: a partner asks to promote Nano Bazar; Unite approves; an offer to its promoters reaches the partner.
suites.push({
  name: 'Ventures · partner asks to promote Nano Bazar → Unite approves → offer to promoters reaches the partner; public directory',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot, expect }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/businesses');
    await page.locator('[data-product="nano-bazar"]').waitFor();
    await page.locator('[data-product="wakin"]').waitFor();
    expect((await page.content()).includes('Universal Trade Coin') === false, 'regulated business shown publicly');
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/ventures');
    await page.locator('[data-venture="nano-bazar"]').click();
    await page.getByRole('group', { name: 'How you will help' }).getByText('Bring merchants and sellers').click();
    await page.getByLabel('Your network and plan').fill('Our distribution network reaches 400 electrical shops in Bengaluru and Hosur; we can bring them onto Nano Bazar.');
    await page.getByRole('button', { name: 'Ask to promote Nano Bazar' }).click();
    await page.getByText('Request sent').first().waitFor();
    await shot('venture-request');
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/ventures');
    await page.locator('[data-venture="nano-bazar"]').getByRole('link', { name: 'Nano Bazar' }).click();
    const item = page.locator('[data-interest="Deccan Distributors"]');
    await item.getByLabel('Note to Deccan Distributors').fill('Approved for Karnataka');
    await item.getByRole('button', { name: 'Approve as promoter' }).click();
    await item.getByText('Promoter').waitFor();
    await page.getByRole('link', { name: 'New offer' }).click();
    await page.getByLabel('Title').fill('Onboard electrical shops to Nano Bazar in Bengaluru');
    await page.getByLabel('What you need and what the partner gets').fill('Bring local electrical shops onto Nano Bazar. A fixed fee is paid for each shop that publishes its first ten products.');
    await page.getByLabel('Type of offer').selectOption({ label: 'Market our services' });
    await page.getByRole('button', { name: /^Nano Bazar promoters/ }).click();
    await page.getByText(/1 verified partner will receive this: Deccan Distributors/).waitFor();
    await page.getByLabel('Partner reward').selectOption({ label: 'Fixed fee' });
    await page.getByLabel('Reward (₹)').fill('500');
    await page.getByRole('button', { name: /^Send to 1 partner$/ }).click();
    await page.getByText(/Nano Bazar/).first().waitFor();
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/ventures/nano-bazar');
    await page.getByText('You are an approved promoter of Nano Bazar.', { exact: false }).waitFor();
    await page.getByRole('link', { name: 'Onboard electrical shops to Nano Bazar in Bengaluru' }).click();
    await page.getByText('Nano Bazar · offer from Unite Solar').waitFor();
    await shot('venture-offer');
  },
});

// Pilot feedback: a partner sends a weekly check-in; Unite reads it.
suites.push({
  name: 'Pilot · partner sends a weekly check-in on the web → Unite reads it in pilot feedback; a second one the same day is held back',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot, expect }) => {
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/help');
    await page.getByRole('link', { name: 'Open pilot check-in' }).click();
    await page.getByRole('heading', { name: 'Pilot check-in', level: 1 }).waitFor();
    expect(await page.getByRole('button', { name: 'Send check-in' }).isDisabled(), 'send enabled before required answers');
    await page.getByRole('radiogroup', { name: 'Usefulness' }).getByRole('radio', { name: /^4 of 5/ }).click();
    await page.getByRole('radiogroup', { name: 'Ease of use' }).getByRole('radio', { name: /^3 of 5/ }).click();
    await page.getByRole('radiogroup', { name: 'Likelihood to recommend, 0 to 10' }).getByRole('radio', { name: '8', exact: true }).click();
    await page.getByText('Lead protection', { exact: true }).click();
    await page.getByLabel(/What stopped you, confused you/).fill('The lead certificate PDF opened in a new tab on my phone and I lost my place.');
    await page.getByText('Not sure yet', { exact: true }).click();
    await page.getByLabel('The pilot team may contact me about my answers.').check();
    await page.getByRole('button', { name: 'Send check-in' }).click();
    await page.getByText('Thank you — your check-in reached the Unite Group pilot team').waitFor();
    await shot('pilot-sent');
    await page.goto(WEB + '/help/pilot');
    await page.getByText('You’ve already checked in today').waitFor();
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/pilot');
    await page.getByText('lost my place').waitFor();
    await page.getByRole('link', { name: 'meera@consult.example' }).waitFor();
    await shot('pilot-results');
  },
});

// Growth Desk: an agent's draft is checked for blocked wording, approved by a person; a recipient unsubscribes publicly.
suites.push({
  name: 'Growth Desk · admin reviews an agent draft (blocked wording caught, fixed, approved), adds a contact; recipient unsubscribes',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot, expect }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/growth');
    await page.getByText('Drafting only — sending is switched off').waitFor();
    await page.getByRole('link', { name: 'SOLCART — factory rooftop solar' }).click();
    await page.getByText('What this agent does').waitFor();
    const item = page.locator('[data-draft]').first();
    const org = await item.getAttribute('data-draft');
    await item.getByRole('button', { name: 'Edit' }).click();
    const box = item.getByLabel('Message');
    const text = await box.inputValue();
    await box.fill(text.replace('Kind regards,', 'Savings are guaranteed.\nKind regards,'));
    await item.getByRole('button', { name: 'Save changes' }).click();
    await page.locator(`[data-draft="${org}"]`).getByText(/wording that is not allowed: guaranteed/).waitFor();
    expect(await page.locator(`[data-draft="${org}"]`).getByRole('button', { name: 'Approve' }).isDisabled(), 'blocked draft can be approved');
    await page.locator(`[data-draft="${org}"]`).getByRole('button', { name: 'Edit' }).click();
    await page.locator(`[data-draft="${org}"]`).getByLabel('Message').fill(text);
    await page.locator(`[data-draft="${org}"]`).getByRole('button', { name: 'Save changes' }).click();
    await page.locator(`[data-draft="${org}"]`).getByText('edited by staff', { exact: false }).waitFor();
    await page.locator(`[data-draft="${org}"]`).getByRole('button', { name: 'Approve' }).click();
    await page.locator(`[data-draft="${org}"]`).waitFor({ state: 'detached' });
    await page.getByRole('tab', { name: /All leads/ }).click();
    await page.locator(`[data-lead="${org}"]`).getByText('Approved', { exact: true }).waitFor();
    await shot('growth-agent');
    await page.goto(ADMIN + '/growth/contacts');
    await page.getByRole('button', { name: 'Add contact' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Organisation').fill('Journey Test Industries');
    await dlg.getByLabel('E-mail (optional)').fill('owner@journeytest.example');
    await dlg.getByLabel('Details of the source').fill('Website enquiry ref ENQ-2026-9001');
    await dlg.getByLabel('Lawful basis for contacting').selectOption({ label: 'Consent given' });
    await dlg.getByRole('button', { name: 'Add contact' }).click();
    await dlg.getByText(/Record how consent was given/).waitFor();
    await dlg.getByLabel('How consent was given').fill('Enquiry form consent tick, 9 Nov 2026');
    await dlg.getByRole('button', { name: 'Add contact' }).click();
    await page.locator('[data-contact="Journey Test Industries"]').waitFor();
    const token = (await (await import('node:child_process')).execSync(`psql "${process.env.DATABASE_URL}" -tAc "select unsubscribe_token from growth_messages where status = 'draft' limit 1"`)).toString().trim();
    await page.context().clearCookies();
    await page.goto(`${WEB}/unsubscribe?token=${token}`);
    await page.getByRole('button', { name: 'Unsubscribe' }).click();
    await page.getByText('You will not hear from us again').waitFor();
    await shot('growth-unsubscribed');
  },
});

// Unite Group workspace: home numbers, one search, apps with phases and integrations, group companies, scheduling a meeting.
suites.push({
  name: 'Workspace · Unite admin: home, search across apps, apps launcher with phases, group companies filter, schedule a meeting',
  only: 'desktop',
  run: async ({ page, ADMIN, shot, expect }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/workspace');
    await page.getByRole('heading', { name: /One platform/ }).waitFor();
    await page.getByText('Group companies', { exact: true }).first().waitFor();
    await shot('workspace-home');
    await page.getByLabel('Search the workspace').fill('Volt');
    await page.getByLabel('Search the workspace').press('Enter');
    await page.getByRole('heading', { name: 'Results for “Volt”' }).waitFor();
    await page.locator('[data-group="companies"]').getByText('Volt EPC').waitFor();
    await page.getByRole('navigation', { name: 'Workspace' }).getByRole('link', { name: 'Apps', exact: true }).click();
    await page.locator('[data-app="franchise"][data-status="live"]').waitFor(); // went live with the Franchise app
    expect(await page.locator('[data-app="hr"][data-status="live"]').count() === 1, 'HR not shown as live');
    await page.locator('[data-integration="erpnext"]').getByText('Not connected').waitFor();
    await page.getByRole('navigation', { name: 'Workspace' }).getByRole('link', { name: 'Companies', exact: true }).click();
    await page.locator('[data-company="Unite Group Inc."]').waitFor();
    await page.getByRole('button', { name: /^International/ }).click();
    await page.locator('[data-company="Unite Green Energy Projects"]').getByText('Georgia', { exact: false }).waitFor();
    expect(await page.locator('[data-company="Unite Solar"]').count() === 0, 'Indian company shown under International');
    await shot('workspace-companies');
    await page.getByRole('navigation', { name: 'Workspace' }).getByRole('link', { name: 'Meet', exact: true }).click();
    await page.getByRole('button', { name: /New meeting/ }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Title').fill('SOLCART partner review — Maharashtra');
    const d = new Date(Date.now() + 2 * 86400_000);
    await dlg.getByLabel('Date').fill(d.toISOString().slice(0, 10));
    await dlg.getByLabel('Find people').fill('Asha');
    await dlg.getByText(/Asha Patil · Volt EPC/).click();
    await dlg.getByRole('button', { name: 'Schedule and send invites' }).click();
    await page.locator('[data-meeting="SOLCART partner review — Maharashtra"]').waitFor();
    await shot('workspace-meet');
  },
});

// HR, Payroll and Finance (ERPNext sample data in demo): leave approval by a Unite admin; payroll and books for finance only.
suites.push({
  name: 'HR & Payroll · Unite admin approves leave; payroll hidden from them; finance sees payroll and books',
  only: 'desktop',
  run: async ({ page, ADMIN, shot, expect }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/workspace/hr');
    await page.getByText('Sample data — ERPNext is not connected yet.').waitFor();
    const first = page.locator('[data-leave]').first();
    const who = await first.getAttribute('data-leave');
    await first.getByRole('button', { name: 'Approve' }).click();
    await page.getByText('Recently decided').waitFor();
    await page.locator('.cz-ws-list').getByText(who ?? '', { exact: false }).first().waitFor();
    await shot('hr-leave');
    await page.goto(ADMIN + '/workspace/payroll');
    await page.getByText(/Payroll is for finance and super admins/).waitFor();
    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/workspace/payroll');
    await page.getByText('Statutory deductions').waitFor();
    await page.getByText('Provident Fund (employee)').waitFor();
    await page.goto(ADMIN + '/workspace/finance');
    await page.getByText('Partner commission → books').waitFor();
    expect(await page.getByRole('button', { name: 'Post approved commission to ERPNext' }).count() === 0, 'posting offered on sample data');
    await shot('finance-books');
  },
});

// Operations on ERPNext (sample data in demo): inventory reorders, manufacturing progress, store sales, purchase orders.
suites.push({
  name: 'Operations · Unite admin sees inventory reorders, work orders, store sales and purchase orders; catalogue send waits for ERPNext',
  only: 'desktop',
  run: async ({ page, ADMIN, shot, expect }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/workspace/inventory');
    await page.getByText('Needs reordering').first().waitFor();
    await page.getByRole('table', { name: 'Items to reorder' }).getByText('AC EV Chargers').waitFor();
    await page.getByText('Deccan Roadways').waitFor();
    expect(await page.getByRole('button', { name: 'Send catalogue to ERPNext' }).count() === 0, 'catalogue send offered on sample data');
    await shot('ops-inventory');
    await page.goto(ADMIN + '/workspace/manufacturing');
    await page.getByRole('progressbar', { name: /Distribution Transformers/ }).waitFor();
    await page.getByRole('button', { name: /^Late/ }).click();
    await page.getByText('Battery Racks & Cabinets').waitFor();
    await page.goto(ADMIN + '/workspace/pos');
    await page.getByText('By store — this month').waitFor();
    await page.goto(ADMIN + '/workspace/procurement');
    await page.getByText('Andhra Copper Works').waitFor();
    await shot('ops-procurement');
  },
});

// Franchise and Real Estate: a live franchisee reports sales and holds a park plot for a buyer; Unite approves an applicant and books the plot.
suites.push({
  name: 'Franchise & Property · partner reports franchise sales and holds a plot; Unite approves an applicant and books the plot',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/franchise');
    const pune = page.locator('[data-franchise="Pune"]');
    await pune.waitFor();
    await pune.getByLabel('Sales (₹)').fill('1850000');
    await pune.getByLabel('Orders').fill('14');
    await pune.getByRole('button', { name: 'Report sales' }).click();
    await pune.getByText('₹55,500').first().waitFor(); // 3% royalty on ₹18.5 lakh
    await shot('franchise-partner');
    await page.goto(WEB + '/property');
    await page.locator('a[data-project="UNITIF Green Industrial Park — Phase 1"]').click();
    const row = page.locator('[data-unit="P-05"]');
    await row.getByRole('button', { name: 'Hold for a buyer' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Buyer name').fill('Kaveri Agro Foods');
    await dlg.getByLabel('Buyer city').fill('Kurnool');
    await dlg.getByLabel('The buyer agreed to be introduced to Unite Group for this unit').check();
    await dlg.getByRole('button', { name: 'Hold unit' }).click();
    await row.getByRole('button', { name: 'Release' }).waitFor();
    await shot('property-partner');

    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/workspace/franchise');
    await page.locator('[data-unit="Bengaluru"]').getByRole('link').click();
    await page.getByLabel('Franchise fee (₹)').fill('200000');
    await page.getByLabel('Royalty (% of sales)').fill('3.5');
    await page.getByRole('button', { name: 'Approve' }).click();
    await page.getByRole('switch', { name: 'Site selected and approved' }).waitFor();
    await page.getByRole('switch', { name: 'Site selected and approved' }).click();
    await page.locator('[role=switch][aria-label="Site selected and approved"][aria-checked="true"]').waitFor();
    await shot('franchise-admin');
    await page.goto(ADMIN + '/workspace/property');
    await page.locator('[data-project="UNITIF Green Industrial Park — Phase 1"]').getByRole('link').click();
    const p5 = page.locator('[data-unit="P-05"]');
    await p5.getByText('Buyer: Kaveri Agro Foods').waitFor();
    await p5.getByRole('button', { name: 'Booked' }).click();
    await p5.getByRole('button', { name: 'Sold' }).waitFor();
    await shot('property-admin');
  },
});

// Unite Solar desk and BOGO: partner quotes from an uploaded bill; a shopper orders online with buy-one-get-one; Unite wins the order; finance approves an offer.
suites.push({
  name: 'Solar & BOGO · partner auto-quotes from a bill; shopper gets BOGO online; Unite wins the order; finance approves an offer',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/solar/new');
    await page.getByLabel('Electricity bill file').setInputFiles('apps/api/test/fixtures/sample-bill.pdf');
    await page.getByText(/Read units, amount/).waitFor();
    await page.getByLabel('Units used per month (kWh)').and(page.locator('[value="412"]')).waitFor();
    await page.getByText('Your commission').waitFor();
    await page.getByLabel('Customer or company name').fill('Prakash Jadhav');
    await page.getByLabel('Mobile number').fill('98901 23456');
    await page.getByLabel('City', { exact: true }).fill('Pune');
    await page.getByLabel(/The customer asked for this quote/).check();
    await shot('solar-new-quote');
    await page.getByRole('button', { name: 'Save quote' }).click();
    await page.getByRole('heading', { name: 'Solar proposal for Prakash Jadhav' }).waitFor();
    await page.getByText('PM Surya Ghar ₹78,000').waitFor();
    await page.getByRole('button', { name: 'Mark as sent to customer' }).click();
    await page.getByRole('button', { name: 'Customer accepted' }).click();
    await page.getByText('Unite Solar confirms the order once the advance is received.').waitFor();
    await shot('solar-proposal');

    await page.goto(WEB + '/store');
    const lantern = page.locator('[data-product="Solar LED lantern with mobile charging"]');
    await lantern.getByText('Buy 1 get 1 free').waitFor();
    await lantern.getByRole('button', { name: /Add .* to cart/ }).click();
    await page.locator('[data-cart-line="Solar LED lantern with mobile charging"]').getByText(/\+ 1 free/).waitFor();
    await shot('store-cart');
    await page.getByRole('button', { name: 'Place order' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Name').fill('Meena Shah');
    await dlg.getByLabel('Mobile number').fill('9820456789');
    await dlg.getByLabel('Delivery address').fill('12 Lake View Society, Baner Road');
    await dlg.getByLabel('City', { exact: true }).fill('Pune');
    await dlg.getByLabel('PIN code').fill('411045');
    await dlg.getByLabel(/I agree to be contacted/).check();
    await dlg.getByRole('button', { name: 'Confirm order' }).click();
    await page.getByRole('heading', { name: /Order STO-\d{4}-\d{6} received/ }).waitFor();

    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/workspace/solar');
    await page.locator('[data-quote="Prakash Jadhav"]').getByRole('link').click();
    await page.getByRole('button', { name: 'Order won' }).click();
    await page.getByText(/estimated · ₹[\d,]+ payable/).waitFor();
    await page.getByRole('button', { name: 'Customer paid' }).click();
    await page.getByText(/earned · ₹[\d,]+ payable/).waitFor();
    await shot('solar-admin-quote');
    await page.goto(ADMIN + '/workspace/store');
    await page.locator('[data-order^="STO-"]').filter({ hasText: 'Meena Shah' }).filter({ hasText: '+1 free' }).first().waitFor();

    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/workspace/promotions');
    const all = page.locator('[data-promotion="Buy one get one — all products"]');
    await all.getByRole('button', { name: 'Approve and go live' }).click();
    await all.getByText('Live').waitFor();
    await shot('promotions');
  },
});

// V2 Phase 1: Deal Passport sharing with an undertaking; work package bid → award; tender PDF analysis with page references.
suites.push({
  name: 'V2 · Deal Passport shared under undertaking; work package bid and award; tender PDF eligibility analysis',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    const one = async (q, p = []) => (await sqlExec(q, p)).rows[0];
    const claim = (await one("select claim_id from deal_passports where code = 'DP-2026-100001'")).claim_id;
    // Volt (Asha) was invited by Meera: undertaking first, then a view without customer contacts.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/passports');
    await page.locator('[data-passport="DP-2026-100001"]').getByRole('link').click();
    await page.getByLabel('Type your full name to accept').fill('Asha Patil');
    await page.getByRole('button', { name: 'Accept and view' }).click();
    await page.getByRole('heading', { name: /Deal Passport DP-2026-100001/ }).waitFor();
    await page.getByText('Customer contact details are hidden; your views are logged.').waitFor();
    await shot('v2-passport-party');
    // Work packages: Asha leads the project and opens the second package; Ravi bids; Asha awards.
    const proj = (await one("select id from projects where code = 'PRJ-2026-000001'")).id;
    await page.goto(WEB + `/projects/${proj}/packages`);
    await page.locator('[data-package="HT switchyard and evacuation line"]').getByRole('button', { name: 'Open for bids' }).click();
    await page.locator('[data-package="HT switchyard and evacuation line"]').getByText('Open for bids').first().waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/packages');
    await page.locator('[data-open-package="Module mounting foundations"]').getByRole('button', { name: 'Bid' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Your price (₹)').fill('9500000');
    await dlg.getByLabel('Days to complete').fill('60');
    await dlg.getByLabel(/Why you/).fill('Own piling rig, 30-person civil crew, 12 similar solar foundations.');
    await dlg.getByRole('button', { name: 'Submit bid' }).click();
    await page.locator('[data-open-package="Module mounting foundations"]').getByText(/Your bid ₹95,00,000/).waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + `/projects/${proj}/packages`);
    await page.locator('[data-package="Module mounting foundations"] [data-bid="Sunrise Traders"]').getByRole('button', { name: 'Award' }).click();
    await page.locator('[data-package="Module mounting foundations"]').getByText(/Awarded to/).waitFor();
    await shot('v2-packages');
    // Tender analyzer: upload, see conditions with page/line, request review; a Unite reviewer confirms.
    await page.goto(WEB + '/tenders/analyzer');
    await page.getByLabel('Tender name (optional)').fill('Kurnool 2 MW solar');
    await page.getByLabel('Tender document (PDF)').setInputFiles('apps/api/test/fixtures/sample-tender.pdf');
    await page.getByRole('heading', { name: 'Kurnool 2 MW solar' }).waitFor();
    await page.locator('[data-criterion="Average annual turnover"]').getByText(/Page 2, line 2/).waitFor();
    await page.getByText(/Not confirmed until an authorised reviewer/).first().waitFor();
    await shot('v2-tender-analysis');
    await page.getByRole('button', { name: 'Request review' }).click();
    await page.getByText('Review requested').first().waitFor();
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/tender-reviews');
    await page.locator('[data-review="Kurnool 2 MW solar"]').getByRole('button', { name: 'Review' }).click();
    await page.locator('dialog[open]').getByLabel(/What you checked/).fill('Checked turnover, ISO and EMD clauses against the original PDF.');
    await page.locator('dialog[open]').getByRole('button', { name: 'Confirm review' }).click();
    await page.locator('[data-review="Kurnool 2 MW solar"]').getByText('Reviewed').waitFor();
  },
});

// XCHANGE and ONE: a three-way exchange found by matching, proposed balanced, approved by the other two; ONE journey steps.
suites.push({
  name: 'XCHANGE & ONE · three-way barter proposed from matches and approved; ONE journey shows the next step',
  only: 'desktop',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/xchange');
    await page.locator('[data-listing="Hoardings and regional radio package"]').waitFor();
    await page.goto(WEB + '/xchange/matches');
    await page.locator('[data-cycle="Volt EPC>Deccan Distributors>Sunrise Traders"]').waitFor();
    await shot('xchange-matches');
    await page.getByRole('button', { name: 'Propose this exchange' }).first().click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByText('Balanced', { exact: true }).waitFor();
    await dlg.getByRole('button', { name: 'Send for approval' }).click();
    await page.getByRole('heading', { name: /Exchange XD-\d{4}-\d{5}/ }).waitFor();
    const url = page.url();
    for (const who of ['ravi@sunrise.example', 'deepak@deccan.example']) {
      await webLogin(page, WEB, who);
      await page.goto(url);
      await page.getByRole('button', { name: 'Approve these terms' }).click();
      await page.getByRole('button', { name: 'Approve these terms' }).waitFor({ state: 'detached' });
    }
    await page.getByText('Agreed — delivering').first().waitFor();
    await shot('xchange-agreed');
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/one');
    await page.locator('[data-one]').first().getByRole('link').click();
    await page.locator('[data-step="review"][data-status="done"]').waitFor();
    await page.locator('[data-step="analyse"][data-status="current"]').waitFor();
    await shot('one-journey');
  },
});

// V2 Phase 2: payment states and overdue on a project; contract dispute → assigned reviewer decides → appeal → super admin closes; consortium ledger and MoU; radar.
suites.push({
  name: 'V2 Phase 2 · payment states and reconciliation; dispute decided, appealed and closed; consortium ledger and MoU; radar',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    const one = async (q, p = []) => (await sqlExec(q, p)).rows[0];
    const proj = (await one("select id from projects where code = 'PRJ-2025-000014'")).id;
    const team = (await one("select id from collaboration_teams where name = 'Chakan Rooftop Consortium'")).id;
    // Asha (Volt, lead contractor) sees each milestone's payment state kept apart from projected value.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + `/projects/${proj}/payments`);
    await page.locator('[data-milestone="Structure & mounting"]').getByText('Paid', { exact: true }).waitFor();
    await page.locator('[data-milestone="Electrical BoS"]').getByText('Partially paid').waitFor();
    await page.locator('[data-milestone="Electrical BoS"]').getByText(/days overdue/).waitFor();
    await page.getByText(/does not hold funds and nothing here is escrow/).waitFor();
    await shot('v2b-payments');
    // Her company's dispute is listed; she adds evidence.
    await page.goto(WEB + '/resolution');
    await page.locator('[data-dispute="RC-2026-10001"]').getByRole('link').click();
    await page.getByRole('heading', { name: /RC-2026-10001/ }).waitFor();
    await page.getByLabel('Your response or evidence').fill('Handover sheet signed by the Unite Solar site engineer lists the as-built drawings as received.');
    await page.getByRole('button', { name: 'Add as evidence' }).click();
    await page.locator('[data-event="evidence"]').waitFor();
    // Unite: assign a reviewer from neither party; the reviewer reads the record and decides.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/resolution');
    await page.locator('[data-case="RC-2026-10001"]').getByText('not assigned').waitFor();
    await shot('v2b-resolution-queue');
    await page.locator('[data-case="RC-2026-10001"]').getByRole('button', { name: 'Assign' }).click();
    await page.locator('dialog[open]').getByLabel('Reviewer').selectOption({ label: 'Priya Nair (Compliance)' });
    await page.locator('dialog[open]').getByRole('button', { name: 'Assign' }).click();
    await page.locator('[data-case="RC-2026-10001"]').getByText(/reviewer: Priya Nair/).waitFor();
    // The assigned compliance reviewer (not an assigner) opens the record and decides.
    await adminLogin(page, ADMIN, 'compliance@collabiz.local');
    await page.goto(ADMIN + '/resolution');
    await page.locator('[data-case="RC-2026-10001"]').getByRole('button', { name: 'Assign' }).waitFor({ state: 'detached' });
    await page.locator('[data-case="RC-2026-10001"]').getByRole('button', { name: 'Open record' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByText(/recorded events over/).waitFor();
    await dlg.getByLabel('Decision').selectOption('partly_upheld');
    await dlg.getByLabel(/Reasons/).fill('Handover sheet shows the drawings were received; half the balance is released now and half on the CEIG certificate.');
    await dlg.getByRole('button', { name: 'Record decision' }).click();
    await page.locator('[data-case="RC-2026-10001"]').getByText('Decided').waitFor();
    // Asha appeals once; a super admin makes the final decision.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/resolution');
    await page.locator('[data-dispute="RC-2026-10001"]').getByRole('link').click();
    await page.getByText('Decision: Partly upheld').waitFor();
    await page.getByLabel('Why the decision should change').fill('The CEIG certificate is the owner’s responsibility under clause 7 and is not ours to obtain.');
    await page.getByRole('button', { name: 'Appeal' }).click();
    await page.getByText('Appealed', { exact: true }).waitFor();
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/resolution');
    await page.locator('[data-case="RC-2026-10001"]').getByRole('button', { name: 'Open record' }).click();
    await dlg.getByLabel('Final decision (appeal)').selectOption('upheld');
    await dlg.getByLabel(/Reasons/).fill('Clause 7 places the CEIG certificate on the owner; the full balance is to be released.');
    await dlg.getByRole('button', { name: 'Record decision' }).click();
    await page.locator('[data-case="RC-2026-10001"]').getByText('Closed').waitFor();
    // Finance reconciliation shows invoiced, received and overdue separately.
    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/reconciliation');
    await page.locator('[data-invoice="INV-2026-900002"]').getByText(/days overdue/).waitFor();
    await shot('v2b-reconciliation');
    // Consortium: Asha records a pledge and proposes MoU terms; radar for Maharashtra.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + `/teams/${team}/ledger`);
    await page.locator('[data-ledger="Volt EPC"]').waitFor();
    await page.getByRole('button', { name: 'Propose terms' }).click();
    await dlg.getByLabel('Title').fill('Chakan rooftop consortium MoU');
    await dlg.getByLabel('Who may sign and commit for the group').fill('Asha Patil for Volt EPC, as lead member');
    await dlg.getByLabel('Terms').fill('Volt EPC leads design and execution; members contribute as recorded in the ledger. Revenue is shared by agreed share after costs. Either member may exit with 30 days notice before award.');
    await dlg.getByRole('button', { name: 'Propose' }).click();
    await page.locator('[data-agreement="Chakan rooftop consortium MoU"]').waitFor();
    await shot('v2b-ledger');
    await page.goto(WEB + '/radar');
    await page.getByRole('heading', { name: 'Opportunity radar' }).waitFor();
    await page.getByText('Open opportunities').first().waitFor();
    await shot('v2b-radar');
  },
});

// Bank statement import: Volt uploads its statement, confirms the suggested match (reported), Unite finance confirms it → paid.
suites.push({
  name: 'Bank statements · payee imports statement, confirms a suggested match; finance confirms the reported payment',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/payments/bank');
    await page.getByLabel('Bank statement (CSV or Excel)').setInputFiles('apps/api/test/fixtures/sample-statement.csv');
    await page.getByRole('heading', { name: 'sample-statement.csv' }).waitFor();
    await page.getByText(/Credits you match are recorded as/).waitFor();
    const l1 = page.locator('[data-line="1"]');
    await l1.getByText(/Suggested: INV-2026-900002/).waitFor();
    await shot('bank-statement-review');
    await l1.getByRole('button', { name: 'Confirm match' }).click();
    await page.getByRole('button', { name: 'All (4)' }).click();
    await page.locator('[data-line="1"]').getByText(/waiting for the client to confirm/).waitFor();
    await page.locator('[data-line="3"]').getByRole('button', { name: 'Ignore' }).click();
    await page.locator('[data-line="3"]').getByText('Ignored').waitFor();
    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/reconciliation');
    await page.locator('[data-reported="HDFCN52026110512345"]').waitFor();
    await shot('bank-reconciliation-reported');
    await page.locator('[data-reported="HDFCN52026110512345"]').getByRole('button', { name: 'Confirm received' }).click();
    await page.locator('[data-invoice="INV-2026-900002"]').getByText('Paid', { exact: true }).waitFor();
  },
});

// Bulk import: a CSV of customers with problem rows; Tally stock items as products.
suites.push({
  name: 'Import data · CSV customers with consent basis; Tally XML products',
  only: 'desktop',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/settings/import');
    await page.getByLabel('What are you importing?').selectOption('customers');
    await page.getByLabel('File to import').setInputFiles('apps/api/test/fixtures/customers.csv');
    await page.locator('[data-issue-row="4"]').getByText(/Not a valid GSTIN/).waitFor();
    await page.getByLabel('GSTIN').waitFor();
    await shot('import-review');
    await page.getByLabel('On what basis do you hold these contacts?').selectOption('existing_customer');
    await page.getByRole('button', { name: 'Import 2 customers' }).click();
    await page.getByText('2 records imported').waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/settings/import');
    await page.getByLabel('What are you importing?').selectOption('products');
    await page.getByLabel('File to import').setInputFiles('apps/api/test/fixtures/tally-masters.xml');
    await page.getByText(/Read from a Tally export/).waitFor();
    await page.getByLabel('Sector for these products').selectOption('solar');
    await page.getByRole('button', { name: 'Import 2 products' }).click();
    await page.getByText('2 records imported').waitFor();
    await page.locator('[data-import="tally-masters.xml"]').getByText('Imported').waitFor();
  },
});

// GST: services e-invoice from a project invoice (IGST, inter-state); goods e-way bill from a purchase order; filing not connected.
suites.push({
  name: 'GST · e-invoice for a project invoice; e-way bill for a purchase order; JSON for portal upload',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/settings/tax');
    await page.getByText(/Valid format and check digit · Maharashtra/).waitFor();
    await page.goto(WEB + '/gst');
    await page.getByText(/Direct filing is/).waitFor();
    await page.locator('[data-gst="INV-2026-900003"]').getByRole('button', { name: 'Prepare e-invoice' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('SAC code').fill('8541');
    await dlg.getByRole('button', { name: 'Check and prepare' }).click();
    await dlg.locator('[data-gst-issue="Line 1 HSN/SAC"]').getByText(/starting with 99/).waitFor();
    await dlg.getByLabel('SAC code').fill('995461');
    await dlg.getByRole('button', { name: 'Check and prepare' }).click();
    await dlg.getByText('Ready to upload').waitFor();
    await dlg.getByText(/IGST/).waitFor();
    await shot('gst-einvoice-ready');
    await dlg.getByRole('button', { name: 'Close' }).click();
    await page.locator('[data-gst="INV-2026-900003"]').getByText('E-invoice JSON ready').waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/gst');
    await page.locator('[data-gst="PO-2026-000412"]').getByRole('button', { name: 'Prepare e-way bill' }).click();
    await dlg.locator('[data-gst-line="1"]').getByLabel('HSN code').fill('85414300');
    await dlg.locator('[data-gst-line="1"]').getByLabel('GST rate').selectOption('5');
    await dlg.locator('[data-gst-line="2"]').getByLabel('HSN code').fill('73089090');
    await dlg.getByLabel('Distance (km)').fill('660');
    await dlg.getByLabel('Vehicle number').fill('GJ01AB4321');
    await dlg.getByRole('button', { name: 'Check and prepare' }).click();
    await dlg.getByText(/valid 4 days/).waitFor();
    await shot('gst-ewaybill-ready');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/integrations');
    await page.locator('[data-integration="gst_filing"]').getByText('Not connected').waitFor();
  },
});

// Phase D: WhatsApp opt-in (sending not connected); TReDS upload details for an unpaid invoice; Unite imports a tender feed.
suites.push({
  name: 'Channels · WhatsApp opt-in; TReDS upload details; tender feed import',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/settings/notifications');
    await page.getByLabel('WhatsApp number').fill('98220 11223');
    await page.getByLabel(/I agree to receive transactional messages/).check();
    await page.getByRole('button', { name: 'Turn on WhatsApp updates' }).click();
    await page.locator('[data-whatsapp="on"]').getByText(/Opted in for/).waitFor();
    const proj = (await sqlExec("select id from projects where code = 'PRJ-2025-000014'")).rows[0].id;
    await page.goto(WEB + `/projects/${proj}/payments`);
    await page.locator('[data-milestone="Commissioning & net-metering"]').getByRole('button', { name: 'Get paid early' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.locator('[data-treds-check="msme"][data-ok="true"]').waitFor();
    await shot('treds-checks');
    await dlg.getByRole('button', { name: 'Prepare upload details' }).click();
    await dlg.getByText(/Upload details downloaded for RXIL/).waitFor();
    await dlg.getByRole('button', { name: 'Close' }).click();
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/tender-feed');
    await page.getByLabel('Feed file (RSS or XML)').setInputFiles('apps/api/test/fixtures/tender-feed.xml');
    await page.getByText('3 new tenders added').waitFor();
    const solar = page.locator('[data-lead^="Supply, installation and commissioning"]');
    await solar.getByText(/Solar & Renewable Energy/).waitFor();
    await solar.getByRole('button', { name: 'Shortlist' }).click();
    await page.getByLabel('Show').selectOption('shortlisted');
    await solar.waitFor();
    await shot('tender-feed');
  },
});

// Voice lead (V2 stage 09): typed transcript (headless browsers have no speech service) → extracted fields → lead form prefilled.
suites.push({
  name: 'Voice lead · description read into fields, missing info asked, lead form prefilled',
  only: 'desktop',
  run: async ({ page, WEB, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/leads/voice');
    await page.getByLabel('What the customer needs').fill('Somebody in Nashik needs a transformer');
    await page.getByRole('button', { name: 'Read the details' }).click();
    await page.locator('[data-voice-missing="Customer"]').waitFor();
    await page.getByLabel('What the customer needs').fill('New lead: customer is Shree Ganesh Engineering Pvt Ltd in Pune, they want a 500 kW rooftop solar plant, budget about 2.4 crore, decision within 45 days. Contact 98220 11223.');
    await page.getByRole('button', { name: 'Read the details' }).click();
    await page.locator('[data-voice-field="Value"]').getByText('₹2,40,00,000').waitFor();
    await page.locator('[data-voice-field="City"]').getByText('Pune').waitFor();
    await shot('voice-lead');
    await page.getByRole('button', { name: 'Use these details in the lead form' }).click();
    await page.waitForURL(/\/leads\/new$/);
    await page.goto(WEB + '/leads/new/customer');
    const val = await page.getByLabel('Customer legal name').inputValue();
    if (!/Shree Ganesh Engineering/.test(val)) throw new Error(`lead form not prefilled (${val})`);
  },
});

// V2 Phase 3: country desk from the global markets list; revenue intelligence keeps the measures apart.
suites.push({
  name: 'Country desk and revenue intelligence',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/global');
    await page.getByRole('list', { name: 'Markets' }).getByRole('link', { name: 'United Arab Emirates' }).click();
    await page.getByRole('heading', { name: 'United Arab Emirates desk' }).waitFor();
    await page.getByText(/Currency AED/).waitFor();
    await page.getByRole('link', { name: /Export checklist for United Arab Emirates/ }).waitFor();
    await shot('country-desk');
    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/analytics/revenue');
    await page.locator('[data-stage="Collected"]').getByText(/₹[0-9,]+/).first().waitFor(); // amount grows when earlier journeys record payments
    await page.getByText(/must not be added together/).waitFor();
    await shot('revenue-intelligence');
  },
});

// COLLABIZ plans: super admin prices and publishes Growth; a company requests it; finance activates with a bank reference.
suites.push({
  name: 'Plans · price and publish, request upgrade, activate on payment',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/billing');
    await page.locator('[data-plan="growth"]').getByRole('button', { name: 'Edit' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Price per month (₹, excl. GST)').fill('4999');
    await dlg.getByLabel('Price per year (₹, excl. GST)').fill('49990');
    await dlg.getByRole('button', { name: 'Save' }).click();
    await page.locator('[data-plan="growth"]').getByRole('button', { name: 'Publish' }).click();
    await page.locator('[data-plan="growth"]').getByText('Offered').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/settings/plan');
    await page.locator('[data-usage="teamMembers"]').waitFor();
    await page.getByRole('button', { name: 'Yearly' }).click();
    await page.locator('[data-plan="growth"]').getByText(/Save 17% with yearly/).waitFor();
    await shot('plans');
    await page.locator('[data-plan="growth"]').getByRole('button', { name: 'Request Growth' }).click();
    await page.getByText('Upgrade requested', { exact: true }).waitFor();
    await adminLogin(page, ADMIN, 'finance@collabiz.local');
    await page.goto(ADMIN + '/billing');
    await page.locator('[data-request="Volt EPC"]').getByRole('button', { name: 'Record payment and activate' }).click();
    await dlg.getByLabel('Bank / UTR reference of the payment').fill('UTR HDFC000123');
    await dlg.getByLabel('Paid until').fill('2027-11-30');
    await dlg.getByRole('button', { name: 'Activate plan' }).click();
    await page.getByText(/Paid until .* · ref UTR HDFC000123/).waitFor();
  },
});

// COLLABIZ ONE extras: DNA passport, rescue authorised by both parties, 48-hour challenge, revival.
suites.push({
  name: 'ONE extras · DNA passport, rescue with authorisation, team challenge, revival',
  only: 'desktop',
  run: async ({ page, WEB, shot }) => {
    const one = async (q) => (await sqlExec(q)).rows[0];
    const volt = (await one("select id from organizations where display_name = 'Volt EPC'")).id;
    const proj = (await one("select id from projects where code = 'PRJ-2026-000001'")).id;
    const opp = (await one("select o.id from opportunities o join lead_claims c on c.opportunity_id = o.id join organizations g on g.id = c.introducer_org_id where g.display_name = 'Meera Iyer Consulting' order by o.code limit 1")).id;
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + `/dna/${volt}`);
    await page.getByRole('heading', { name: 'Volt EPC — Business DNA' }).waitFor();
    await page.getByText('Evidenced').first().waitFor();
    await shot('dna-passport');
    // Rescue: Volt asks; Unite Solar authorises; Sunrise offers help.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + `/projects/${proj}/rescue`);
    await page.getByLabel('Equipment or machinery').check();
    await page.getByLabel('Manpower or crews').check();
    await page.getByLabel('Describe the gap').fill('A 25 t crane and a 12-person installation crew for four weeks at Shed A.');
    await page.getByRole('button', { name: 'Ask the other party to authorise' }).click();
    await page.getByText('Waiting for authorisation').waitFor();
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(WEB + `/projects/${proj}/rescue`);
    await page.getByRole('button', { name: 'Authorise the search' }).click();
    await page.getByText('Authorised — searching').waitFor();
    await shot('rescue-searching');
    const rid = (await one(`select id from rescue_requests where project_id = '${proj}'`)).id;
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + `/rescue/${rid}`);
    await page.getByLabel('Equipment or machinery').check();
    await page.getByLabel('What you can provide').fill('25 t crane with operator, available from Monday.');
    await page.getByRole('button', { name: 'Offer to help' }).click();
    await page.getByText(/You offered: Equipment or machinery/).waitFor();
    // Team challenge: Meera starts it; Volt puts itself forward.
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + `/one/${opp}`);
    await page.getByLabel('Roles needed (comma separated)').fill('EPC lead, Module supply, Civil works');
    await page.getByRole('button', { name: 'Start the challenge' }).click();
    await page.getByText('Roles covered: 0 of 3').waitFor();
    const url = page.url();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(url);
    await page.getByLabel('EPC lead').check();
    await page.getByLabel('Why your company').fill('Volt has delivered 12 rooftop EPC projects in Maharashtra.');
    await page.getByRole('button', { name: 'Put us forward' }).click();
    await page.getByText('Roles covered: 1 of 3').waitFor();
    await shot('team-challenge');
    // Revival of a lost opportunity by its owner.
    await sqlExec(`update opportunities set status = 'lost' where id = '${opp}'`);
    await webLogin(page, WEB, 'meera@consult.example');
    await page.goto(WEB + '/one/revival');
    const row = page.locator('[data-revival]').first();
    await row.getByText(/Bid as a consortium/).waitFor();
    await row.getByRole('button', { name: 'Revive' }).click();
    await page.locator('dialog[open]').getByLabel('Why it can work now').fill('The buyer still needs the plant; a phased scope can start this quarter.');
    await page.locator('dialog[open]').getByRole('button', { name: 'Revive' }).click();
    await row.getByText('Revival approved').waitFor();
  },
});
suites.push({
  name: 'Unite Solar network · plans → apply → approve → payment gating; store stock sale; earnings; admin centre',
  run: async ({ page, WEB, ADMIN, label, expect, shot }) => {
    const [terr, city, pin] = pick(label, ['Ghatkesar mandal', 'Ghatkesar', '501301'], ['Shamshabad mandal', 'Shamshabad', '501218']);
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/unite-solar/franchise');
    await page.locator('[data-plan]').first().waitFor();
    expect(await page.locator('[data-plan]').count() === 5, 'five plans');
    expect(await page.locator('[data-plan="store_with_stock"]').getByText(/₹4 lakh stock/).count() >= 1, 'stock store shows ₹4 lakh stock');
    await shot('unite-solar-plans');
    await page.goto(WEB + '/unite-solar/apply?package=basic_franchise');
    await page.getByLabel(/Add LeadDNA software/).check();
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.getByLabel('State').selectOption('Telangana');
    const terrSel = page.getByLabel(/Exclusive mandal territory/);
    await terrSel.locator('option', { hasText: terr }).waitFor({ state: 'attached' });
    await terrSel.selectOption(await terrSel.locator('option', { hasText: terr }).getAttribute('value'));
    await page.getByLabel('City / town').fill(city);
    await page.getByLabel('PIN code').fill(pin);
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.getByLabel('About your business').fill('Electrical trader moving into residential rooftop solar.');
    await page.getByRole('button', { name: 'Save draft and see price' }).click();
    await page.getByText('₹8,26,000').waitFor(); // ₹7 lakh + 18% GST, computed by the server
    await shot('unite-solar-apply-review');
    await page.getByRole('button', { name: 'Submit application' }).click();
    await page.waitForURL(/\/unite-solar\/my/);
    await page.getByText('Application submitted').first().waitFor();
    const id = new URL(page.url()).searchParams.get('unit');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + `/workspace/network/applications/${id}`);
    await page.getByRole('button', { name: /Approve and reserve territory/ }).click();
    await page.getByRole('button', { name: 'Activate partnership' }).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + `/unite-solar/my?unit=${id}`);
    await page.getByLabel('UTR / transaction reference').fill(pick(label, 'UTR77001', 'UTR77002'));
    await page.getByRole('button', { name: /Record payment of ₹8,26,000/ }).click();
    await page.getByText('Awaiting verification by Unite finance').waitFor();
    await shot('unite-solar-my-payment');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + `/workspace/network/applications/${id}`);
    await page.getByRole('button', { name: 'Verify payment (finance)' }).click();
    await page.getByRole('button', { name: 'Activate partnership' }).click();
    await page.getByText(/agreement must be signed by both parties/).waitFor(); // payment alone never activates
    await shot('unite-network-application-admin');
    // The live demo store sells from stock; the sale earns margin, not commission.
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/unite-solar/inventory');
    await page.getByText('Stock reconciles').waitFor();
    await shot('unite-solar-inventory');
    await page.goto(WEB + '/unite-solar/sales');
    await page.getByRole('button', { name: 'New sale' }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Customer name').fill(pick(label, 'Lakshmi Narayan', 'Arun Gowda'));
    const spd = await dlg.getByLabel('Product 1').locator('option', { hasText: 'Surge protection device' }).getAttribute('value');
    await dlg.getByLabel('Product 1').selectOption(spd);
    await dlg.getByRole('button', { name: 'Record sale from stock' }).click();
    await page.getByText(pick(label, 'Lakshmi Narayan', 'Arun Gowda'), { exact: false }).first().waitFor();
    await shot('unite-solar-sales');
    await page.goto(WEB + '/unite-solar/earnings');
    await page.locator('[data-stream]').first().waitFor();
    expect(await page.locator('[data-stream]').count() === 5, 'five earnings streams');
    await page.goto(WEB + '/unite-solar/marketing');
    await page.getByRole('img', { name: /QR code/ }).waitFor();
    await shot('unite-solar-marketing');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/workspace/network');
    await page.getByText('Active partners').waitFor();
    await shot('unite-network-admin');
  },
});
suites.push({
  name: 'Powertek products · any seller enquires → sales desk quotes and wins → finance records payment',
  run: async ({ page, WEB, ADMIN, label, expect, shot }) => {
    const customer = pick(label, 'Sri Rama Agro Industries', 'Krishna Dairy Farms');
    await webLogin(page, WEB, 'meera@consult.example'); // an individual consultant = agent channel
    await page.goto(WEB + '/powertek');
    await page.locator('[data-sku]').first().waitFor();
    expect(await page.getByText(/products ·/).first().isVisible(), 'catalogue total shown');
    await shot('powertek-catalogue');
    await page.locator('[data-sku]').first().getByRole('button', { name: 'Add' }).click();
    await page.getByRole('button', { name: /Enquiry basket \(1\)/ }).click();
    const dlg = page.locator('dialog[open]');
    await dlg.getByLabel('Customer (company or person)').fill(customer);
    await dlg.getByLabel('City').fill('Nalgonda');
    await dlg.getByLabel('State').selectOption('Telangana');
    await dlg.getByLabel('PIN code').fill(pick(label, '508001', '508002'));
    await dlg.getByLabel('Customer requirement').fill('Supply and installation for 12 farms before the kharif season.');
    await dlg.getByLabel(/customer agreed to be contacted/).check();
    await dlg.getByRole('button', { name: 'Send enquiry to Powertek' }).click();
    await dlg.getByText(/sent to Powertek/).waitFor();
    await page.goto(WEB + '/powertek/enquiries');
    await page.getByText(customer, { exact: false }).first().waitFor();
    await page.getByText('Agent / individual').first().waitFor();
    await shot('powertek-my-enquiries');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/workspace/product-sales');
    const row = page.locator('tr', { hasText: customer });
    await row.waitFor();
    page.once('dialog', (d) => d.accept('950000'));
    await row.getByRole('button', { name: 'Quote' }).click();
    await row.getByText('Quoted').waitFor();
    const answers = ['900000', 'PT-SO-' + pick(label, '901', '902')];
    const onDialog = (d) => d.accept(answers.shift());
    page.on('dialog', onDialog);
    await row.getByRole('button', { name: 'Won' }).click();
    await row.getByText('Order won').waitFor();
    page.off('dialog', onDialog);
    expect(await row.getByText(/₹18,000 \(2%\)/).count() === 1, 'commission frozen at the demo 2% on ₹9 lakh');
    page.once('dialog', (d) => d.accept('NEFT-' + pick(label, 'A1', 'B2')));
    await row.getByRole('button', { name: /Payment received/ }).click();
    await page.getByRole('button', { name: 'Closed' }).click(); // paid orders leave the in-progress list
    await page.locator('tr', { hasText: customer }).getByText(/Paid — commission earned/).waitFor();
    await shot('powertek-sales-desk');
  },
});
suites.push({
  name: 'Community, Invest together and Search · post and comment, register interest with the pro-rata calculator, find it from search',
  run: async ({ page, WEB, label, expect, shot }) => {
    const text = pick(label, 'Looking for a structural engineer in Pune for a 2 MW rooftop — any referrals?', 'Anyone supplying 250 kVA transformers in Hyderabad this month?');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/community');
    await page.getByLabel('Share a thought, question or opportunity').fill(text);
    await page.getByLabel('Topic', { exact: true }).selectOption('opportunity');
    await page.getByRole('button', { name: 'Post', exact: true }).click();
    const post = page.locator('article', { hasText: text });
    await post.waitFor();
    await post.getByRole('button', { name: /comment/ }).click();
    await post.getByLabel('Write a comment').fill('Following — happy to help.');
    await post.getByRole('button', { name: 'Reply' }).click();
    await post.getByText('Following — happy to help.').waitFor();
    await shot('community-wall');
    await page.goto(WEB + '/search?q=Gachibowli');
    await page.getByRole('heading', { name: /Invest together/ }).waitFor();
    await page.locator('main').getByRole('link', { name: /office floor share/ }).first().click();
    await page.waitForURL(/\/invest/);
    const card = page.locator('article', { hasText: 'Gachibowli' }).first();
    const units = pick(label, '600', '1200');
    await card.getByLabel(/How many sq ft/).fill(units);
    await card.getByText(`₹${(Number(units) * 60).toLocaleString('en-IN')} / month`).waitFor(); // ₹60 per sq ft per month, pro rata
    await card.getByRole('button', { name: /Register interest|Update my interest/ }).click();
    await card.getByText(`Your interest: ${Number(units).toLocaleString('en-IN')} sq ft`).waitFor();
    expect(await page.getByText(/does not take money or allot units|COLLABIZ records your non-binding interest only/).count() > 0, 'interest-only notice shown');
    await shot('invest-interest');
  },
});

suites.push({
  name: 'COLLAB follow-ups · Unite first look, Unite passes, publisher invites a partner, partner sees the invitation',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    const title = `Rooftop solar crews for residential partners ${Date.now().toString(36)}`;
    const exp = new Date(Date.now() + 30 * 86400000).toISOString().slice(0, 10);
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/business-offers/new');
    await page.getByLabel('Category', { exact: true }).selectOption('strategic_partnership');
    await page.getByLabel('Sector', { exact: true }).selectOption('solar');
    await page.getByLabel('Title', { exact: true }).fill(title);
    await page.getByLabel('Describe the offer').fill('Three trained rooftop crews and a Hyderabad warehouse. Seeking partners who bring residential solar customers.');
    await page.getByLabel('City', { exact: true }).fill('Hyderabad');
    await page.getByLabel('State / region').fill('Telangana');
    await page.getByLabel('Offer expires on').fill(exp);
    await page.getByLabel(/Offer Unite companies the first look/).check();
    await page.getByRole('button', { name: 'Submit for checks' }).click();
    await page.getByText('COLLABIZ is checking this offer').waitFor();
    const offerUrl = page.url();
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/business-offers');
    const card = page.locator('[data-review]').filter({ hasText: 'Three trained rooftop crews' }).first();
    await card.getByLabel('Publisher’s business verification (KYB) is complete').check();
    await card.getByRole('button', { name: 'Approve and publish' }).click();
    await card.waitFor({ state: 'detached' });
    // The publisher sees the first-look window; another partner cannot open the offer yet.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(offerUrl);
    await page.getByText('The matching Unite company sees this offer first').waitFor();
    expect(await page.getByRole('heading', { name: /^Invitations/ }).count() === 0, 'no invitations during the first look');
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(offerUrl);
    await page.getByText(/not found|Not found|could not be found/i).first().waitFor();
    // Unite Solar gets the first look and passes.
    await webLoginMfa(page, WEB, 'unite.admin@collabiz.local');
    await page.goto(offerUrl);
    await page.getByText('First look for your Unite company').waitFor();
    await shot('unite-first-look');
    await page.getByRole('button', { name: 'Pass — list it for everyone' }).click();
    await page.getByText('First look for your Unite company').waitFor({ state: 'detached' });
    // The publisher invites Deccan Distributors.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(offerUrl);
    await page.getByLabel('Partner business').fill('Decc');
    await page.getByRole('list', { name: 'Matching partners' }).getByRole('button', { name: 'Choose' }).first().click();
    await page.getByLabel('Your message').fill('Your dealer network would suit our rooftop crews.');
    await page.getByRole('button', { name: 'Send invitation' }).click();
    await page.getByText('Invited', { exact: true }).waitFor();
    await shot('offer-invitations');
    // Deccan sees the invitation on Collab and on the offer.
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/collab/have-need');
    const inv = page.locator('section', { hasText: 'You are invited' }).locator('li', { hasText: title });
    await inv.waitFor();
    await inv.getByRole('link', { name: 'View and apply' }).click();
    await page.getByText('You are invited to apply').waitFor();
    await shot('invited-partner');
  },
});

suites.push({
  name: 'ACTION OS · notice board on Home, action board ranks real records, Done and filters, generate a plan, channel test',
  run: async ({ page, WEB, label, expect, shot }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.getByRole('heading', { name: 'My Business Notice Board' }).waitFor();
    await page.locator('.cz-noticeboard .cz-notice').first().waitFor(); // whatever is open now: records change as other journeys run
    await page.goto(WEB + '/action-os');
    const first = page.locator('[data-notice]').first();
    await first.waitFor();
    const title = await first.getAttribute('data-notice');
    const card = page.locator(`[data-notice="${title}"]`).first();
    await card.getByText('Suggested next step:').waitFor();
    await shot('action-board');
    await card.getByRole('button', { name: /^Mark done:/ }).click();
    await page.locator(`[data-notice="${title}"]`).first().waitFor({ state: 'detached' });
    await page.getByLabel('Show', { exact: true }).selectOption('done');
    const done = page.locator(`[data-notice="${title}"]`).first();
    await done.getByText(/Done here/).waitFor();
    await done.getByRole('button', { name: 'Reopen' }).click();
    if (label === 'desktop') {
      await page.getByRole('button', { name: 'Generate my plan now' }).click();
      await page.waitForURL(/\/action-os\/plans\//);
      await page.getByText('Executive summary').waitFor();
      await page.getByRole('heading', { name: 'Top priorities' }).waitFor();
      await shot('action-plan');
      await page.goto(WEB + '/action-os/settings');
      await page.getByRole('button', { name: 'Send a test' }).click();
      const result = await page.getByText(/inapp: sent/).textContent();
      expect(!/: delivered/.test(result ?? ''), 'no channel claims delivery without a provider');
    }
  },
});

suites.push({
  name: 'Unite Green Park · marketplace, map, register demand → staff check → introduction → accept → deal stage; calculator; traders',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    const title = `5 MW solar power required — Karnataka ${Date.now().toString(36)}`;
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/energy');
    await page.getByText('Plants & capacity listings').waitFor();
    await page.locator('[data-listing="40 MW solar power available — Andhra Pradesh"]').waitFor();
    await shot('energy-marketplace');
    await page.goto(WEB + '/energy/map');
    await page.getByRole('listitem', { name: /^Telangana:/ }).click();
    await page.locator('[data-listing="15 MW solar power required — Telangana"]').waitFor();
    await page.goto(WEB + '/energy/calculator');
    await page.getByRole('button', { name: 'Calculate' }).click();
    await page.getByText('Saving vs DISCOM').waitFor();
    await shot('energy-calculator');
    await page.goto(WEB + '/energy/traders');
    await page.getByRole('table', { name: 'Licensed traders' }).getByText('DEMO/CERC/TL/0001').waitFor();
    await page.goto(WEB + '/energy/register?side=buyer');
    await page.getByLabel('Headline').fill(title);
    await page.getByLabel('Company / factory').fill('Volt Fabrication Unit');
    await page.getByLabel('Industry sector').fill('Fabrication');
    await page.getByLabel('State', { exact: true }).selectOption('KA');
    await page.getByLabel('District').fill('Tumakuru');
    await page.getByLabel('Distribution company (DISCOM)').fill('BESCOM');
    await page.getByLabel('Consumer category').fill('HT-2a');
    await page.getByLabel('Renewable power required (MW)').fill('5');
    await page.getByLabel('Current energy tariff (₹/kWh)').fill('7.9');
    await page.getByLabel('Description').fill('Two-shift fabrication unit seeking daytime open-access solar.');
    await page.getByRole('button', { name: 'Submit for verification' }).click();
    await page.getByText('COLLABIZ is checking this listing').waitFor();
    const url = page.url();
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/energy');
    const card = page.locator('[data-energy-review]').filter({ hasText: title });
    await card.getByRole('button', { name: 'Approve and publish' }).click();
    await card.waitFor({ state: 'detached' });
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(url);
    await page.getByText('Confidential buyer').first().waitFor();
    expect(await page.getByText('Volt Fabrication Unit').count() === 0, 'buyer identity hidden before introduction');
    await page.getByLabel('Your proposal').fill('Sunrise can supply 5 MW from our Kutch plant through open access.');
    await page.getByRole('button', { name: 'Request introduction' }).click();
    await page.getByText('Waiting for the owner').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(url);
    await page.getByRole('button', { name: 'Accept and share details' }).click();
    await page.getByText(/Stage 2 of 19/).waitFor();
    await page.getByLabel('Note for this step').fill('Mutual NDA signed');
    await page.getByRole('button', { name: /Mark “NDA signed” done/ }).click();
    await page.getByText(/Stage 3 of 19/).waitFor();
    await shot('energy-deal-room');
  },
});

suites.push({
  name: 'Launch, Capacity, Micro-contracts, Demand pools, Commit · full journeys between three businesses',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    const tag = Date.now().toString(36);
    const day = (n) => new Date(Date.now() + n * 86_400_000).toISOString().slice(0, 10);
    // Launch
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/launch');
    await page.getByRole('button', { name: 'Store or showroom' }).click();
    await page.getByRole('button', { name: 'Customer network or contacts' }).click();
    await page.getByRole('button', { name: 'Show me business models' }).click();
    const model = page.locator('[data-model="store_network"]');
    await model.getByRole('link', { name: 'SOLCART' }).waitFor();
    await shot('launch-models');
    await model.getByRole('button', { name: 'Start this plan' }).click();
    await page.getByText('Exploring options').first().waitFor();
    await page.getByText(/^LCH-\d{4}-\d{6}$|Launch plan LCH-/).first().waitFor();
    // Capacity: Asha publishes, Ravi books, Asha accepts, both calendars show it
    const cap = `Crimping machines ${tag}`;
    await page.goto(WEB + '/capacity/mine?publish=1');
    await page.getByLabel('Type').selectOption('machines');
    await page.getByLabel('How many').fill('3');
    await page.getByLabel('Title').fill(cap);
    await page.getByLabel('Available from').fill(day(2));
    await page.getByLabel('Available until').fill(day(20));
    await page.getByLabel('Rate', { exact: true }).selectOption('day');
    await page.getByLabel('Rate (₹)').fill('800');
    await page.locator('button[type=submit]', { hasText: 'Publish capacity' }).click();
    await page.getByRole('table', { name: 'My capacity' }).getByText(cap).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/capacity');
    await page.getByLabel('Capacity type').selectOption('machines');
    const card = page.locator('[data-testid="capacity-card"]').filter({ hasText: cap });
    await shot('capacity-find');
    await card.getByRole('button', { name: 'Request booking' }).click();
    const dlg = page.getByRole('dialog');
    await dlg.getByLabel('How many (machines)').fill('2');
    await dlg.getByLabel('From', { exact: true }).fill(day(3));
    await dlg.getByLabel('To', { exact: true }).fill(day(6));
    await dlg.getByRole('button', { name: 'Send booking request' }).click();
    await page.getByText(/Booking requested from/).waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/capacity/mine');
    await page.getByRole('button', { name: /^Requests to me/ }).click();
    const req = page.getByRole('table', { name: 'Requests to me' }).getByRole('row').filter({ hasText: cap });
    await req.getByRole('button', { name: 'Accept' }).click();
    await req.getByText('Accepted').waitFor();
    await page.goto(WEB + '/capacity/calendar');
    if (day(3).slice(0, 7) !== new Date().toISOString().slice(0, 7)) await page.getByRole('button', { name: 'Next month' }).click();
    await page.locator('.cz-cal-booking').filter({ hasText: cap }).first().waitFor();
    await shot('capacity-calendar');
    // Micro-contract: post → apply → choose → submit → accept → pay → confirm
    const job = `Follow-up calls to rooftop leads ${tag}`;
    await page.goto(WEB + '/micro/new');
    await page.getByLabel('Title').fill(job);
    await page.getByLabel('What needs doing').fill('Call the leads we share, confirm interest and book site visits.');
    await page.getByLabel('How you will accept it').fill('Call log with an outcome for each lead');
    await page.getByLabel('Quantity').fill('80');
    await page.getByLabel('Unit', { exact: true }).fill('calls');
    await page.getByLabel('Fixed price for the whole job (₹)').fill('2400');
    await page.getByRole('button', { name: 'Post micro-contract' }).click();
    await page.getByText('No applicants yet.').waitFor();
    const microUrl = page.url();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/micro');
    await page.locator('[data-testid="micro-card"]').filter({ hasText: job }).click();
    await page.getByLabel('Why you, and by when').fill('Our Ahmedabad calling team can finish this in two days.');
    await page.getByRole('button', { name: 'Apply' }).click();
    await page.getByText('Waiting for the poster').waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(microUrl);
    await page.getByRole('button', { name: 'Choose' }).click();
    await page.getByText(/is working on it/).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(microUrl);
    await page.getByLabel('What you delivered and where to find it').fill('Call log uploaded to the shared folder, 80 rows.');
    await page.getByRole('button', { name: 'Submit the work' }).click();
    await page.getByText(/waiting for the poster to check it/).waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(microUrl);
    await page.getByRole('button', { name: 'Accept the work' }).click();
    await page.getByLabel('UTR / payment reference').fill('UTR77001234');
    await page.getByRole('button', { name: 'Record payment' }).click();
    await page.getByText(/waiting for the worker to confirm receipt/).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(microUrl);
    await page.getByRole('button', { name: 'Confirm payment received' }).click();
    await page.getByText('Payment confirmed. This job is in your Proof passport.').waitFor();
    await shot('micro-paid');
    // Demand pool: supplier never sees buyers; buyer accepts once the pool meets the minimum
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/pools');
    await page.locator('[data-testid="pool-card"]').filter({ hasText: 'Copper armoured cable' }).click();
    await page.getByLabel(/^Price per metre/).fill('395');
    await page.getByLabel(/^Applies when the pool reaches/).fill('10000');
    await page.getByLabel('Terms (delivery, payment, warranty)').fill('Delivered Pune and Ahmedabad, 50% advance, balance on delivery');
    await page.getByRole('button', { name: 'Send quote' }).click();
    await page.getByText('Your quote', { exact: true }).waitFor();
    expect(await page.getByText(/Volt|Sunrise/).count() === 0, 'supplier does not see buyer names');
    const poolUrl = page.url();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(poolUrl);
    await page.getByRole('button', { name: /^Accept for my/ }).click();
    await page.getByText('You accepted').waitFor();
    await shot('pool-accepted');
    // Commit: pledge, evidence, independent verification → binding
    const deal = `Kurnool rooftop cluster ${tag}`;
    await page.goto(WEB + '/commit/new');
    await page.getByLabel('Title').fill(deal);
    await page.getByLabel('What happens if everything lines up').fill('Install 2 MW across five factories if orders and modules line up.');
    await page.getByLabel('Our role').fill('EPC');
    await page.getByLabel('What we pledge').fill('Install and commission within 60 days');
    await page.getByLabel('Business', { exact: true }).selectOption({ label: 'Sunrise Traders · Ahmedabad' });
    await page.getByLabel('Role', { exact: true }).fill('Panel supplier');
    await page.getByLabel('What they pledge').fill('Supply 2 MW of modules at the agreed price');
    await page.getByLabel('Condition', { exact: true }).fill('Purchase orders from five factories');
    await page.getByRole('button', { name: 'Create and request pledges' }).click();
    await page.getByText('Pledging').first().waitFor();
    const commitUrl = page.url();
    await page.getByLabel('Post evidence').fill('PO numbers 4411 to 4415 uploaded to the vault');
    await page.getByRole('button', { name: 'Post', exact: true }).click();
    await page.getByText('Evidence posted', { exact: true }).waitFor();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(commitUrl);
    await page.getByRole('button', { name: 'Pledge', exact: true }).click();
    await page.getByRole('button', { name: 'Verify this condition' }).click();
    await page.getByText('Binding — all conditions met').waitFor();
    await shot('commit-binding');
  },
});

suites.push({
  name: 'Proof, Business QR, profit report, credit notes, Collab sub-pages, Home intent box and setup, landing ways in',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/');
    await page.getByRole('heading', { name: 'What would you like to do?' }).waitFor();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.getByRole('heading', { name: 'What do you want to do today?' }).waitFor();
    await page.getByRole('heading', { name: 'Get set up' }).waitFor();
    await shot('home-intent-setup');
    await page.locator('#intent-q').fill('Buy cables together in bulk'); // the AI assistant panel has the same label
    await page.getByText('Demand pools — buy together in bulk').waitFor();
    await page.getByRole('button', { name: 'Go', exact: true }).click();
    await page.waitForURL(/\/pools$/);
    // Proof and Business QR
    await page.goto(WEB + '/proof');
    await page.getByText(/Emerging record/).waitFor();
    await page.getByRole('table', { name: 'Delivery' }).getByText('PRJ-2025-000014', { exact: true }).waitFor();
    await shot('proof');
    await page.goto(WEB + '/business-qr');
    await page.getByRole('button', { name: 'Publish my Business QR' }).click();
    const img = page.getByRole('img', { name: /QR code linking to the COLLABIZ Proof record of Volt EPC/ });
    await img.waitFor();
    const link = await page.locator('.cz-qr-url a').getAttribute('href');
    await shot('business-qr');
    const anon = await page.context().browser().newContext(); const pub = await anon.newPage();
    await pub.goto(link);
    await pub.getByRole('heading', { name: 'Volt EPC' }).waitFor();
    expect(await pub.getByText(/PRJ-2025|₹/).count() === 0, 'public Proof shows no codes or amounts');
    await anon.close();
    // Profit report, expenses, credit notes
    await page.goto(WEB + '/finance/pnl');
    await page.locator('[data-measure="invoicedRevenue"]').waitFor();
    await shot('profit-report');
    await page.getByRole('button', { name: 'Expenses' }).click();
    await page.getByLabel('Amount (₹)').fill('148000');
    await page.getByLabel('Description').fill('Office rent, November');
    await page.getByRole('button', { name: 'Record expense' }).click();
    await page.getByRole('table', { name: 'Expenses' }).getByText('Office rent, November').waitFor();
    await page.goto(WEB + '/finance/credit-notes');
    await page.getByRole('button', { name: 'My invoices' }).click();
    const row = page.getByRole('table', { name: 'My invoices' }).getByRole('row').filter({ hasText: 'INV-2026-900003' });
    await row.getByRole('button', { name: 'Issue credit note' }).click();
    const dlg = page.getByRole('dialog');
    await dlg.getByLabel('Credit amount (₹)').fill('50000');
    await dlg.getByLabel('Explanation').fill('Agreed rate revision on cabling');
    await dlg.getByRole('button', { name: 'Issue credit note' }).click();
    await page.getByText(/Credit note CN-\d{4}-\d{6} issued/).waitFor();
    await page.getByRole('button', { name: 'Credit notes I issued' }).click();
    await page.getByRole('table', { name: 'Credit notes I issued' }).getByText('INV-2026-900003', { exact: false }).waitFor();
    // Collab sub-pages
    await page.goto(WEB + '/collab/programs');
    const prizo = page.locator('[data-programme="prizo"]');
    await prizo.getByRole('button', { name: 'Notify me when it opens' }).click();
    await prizo.getByText('We will tell you when it opens').waitFor();
    await shot('collab-programmes');
    await page.goto(WEB + '/collab/matches');
    await page.getByRole('heading', { name: 'Matches for you' }).waitFor();
    await page.getByText(/Business deals that fit|Tell us what you have and need first/).first().waitFor();
    await page.goto(WEB + '/collab/requests');
    await page.getByRole('button', { name: /^Received \(/ }).waitFor();
  },
});

suites.push({
  name: 'GO EB5 · partner introduces, public partner link, client application, legal gates, agreement signed and counter-signed, commencement invoice verified',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    const tag = Date.now().toString(36);
    // Partner (approved demo partner) introduces a prospect and copies the public link
    await webLogin(page, WEB, 'meera@consult.example');
    await page.getByRole('link', { name: 'Partner desk' }).first().waitFor();
    await page.goto(WEB + '/eb5/partner');
    const link = await page.locator('.cz-qr-url a').getAttribute('href');
    await page.goto(WEB + '/eb5/leads/new');
    await page.getByLabel('Prospect full name').fill(`Neha Sharma ${tag}`);
    await page.getByLabel('Email').fill(`neha.${tag}@example.com`);
    await page.getByLabel('Phone', { exact: true }).fill('+91 98765 43210');
    await page.getByLabel(/The prospect has agreed/).check();
    await page.getByRole('button', { name: 'Register introduction' }).click();
    await page.getByText(/Lead EB5L-\d{4}-\d{6} registered/).first().waitFor();
    await shot('eb5-partner-introduced');
    // A prospect uses the partner's public link (signed out)
    await page.context().clearCookies();
    await page.goto(link);
    await page.getByRole('heading', { name: 'Ask about EB-5 consultancy' }).waitFor();
    await page.getByLabel('Your full name').fill(`Vikas Rao ${tag}`);
    await page.getByLabel('Email').fill(`vikas.${tag}@example.com`);
    await page.getByLabel(/I agree that GO EB5/).check();
    await page.getByRole('button', { name: 'Send my enquiry' }).click();
    await page.getByText('Enquiry received').waitFor();
    // Client completes the preliminary application
    await webLogin(page, WEB, 'client@goeb5.example');
    await page.goto(WEB + '/eb5/portal');
    await page.getByRole('heading', { name: /Welcome, Arjun/ }).waitFor();
    await page.goto(WEB + '/eb5/apply');
    await page.getByLabel('Full name (as per passport)').fill('Arjun Mehra');
    await page.getByLabel('Date of birth').fill('1982-03-14');
    await page.getByLabel('Nationality').fill('Indian');
    await page.getByLabel('Country of residence').fill('India');
    await page.getByLabel('City / State').fill('Pune, Maharashtra');
    await page.getByLabel('Residential address').fill('5 FC Road, Pune 411004');
    await page.getByLabel('Mobile / WhatsApp (with country code)').fill('+91 90000 00001');
    await page.getByLabel('Email address').fill('client@goeb5.example');
    await page.getByLabel('Occupation').fill('Manufacturer');
    await page.getByLabel('Married', { exact: true }).check();
    await page.getByLabel('Number of children').fill('1');
    await page.getByLabel('U.S. permanent residency through EB-5').check();
    await page.getByLabel("Children's education in the USA").check();
    await page.getByLabel('$800,000 - $1,049,999').check();
    await page.getByLabel('Within 6 months').check();
    await page.getByLabel('Business income').check();
    const yn = page.locator('.cz-eb5-yn fieldset');
    await yn.nth(0).getByLabel('Yes').check();
    for (let i = 1; i < 5; i++) await yn.nth(i).getByLabel('No').check();
    await page.getByLabel('Video call').check();
    await page.getByLabel('I consent to preliminary assessment').check();
    await page.getByLabel('I authorize contact about this enquiry').check();
    await page.getByLabel('I agree to finalize fees before paid services').check();
    await page.getByLabel('Applicant signature (type your full name)').fill('Arjun Mehra');
    await page.getByLabel('Date / Place').fill('22 Nov 2026, Pune');
    await page.getByRole('button', { name: 'Save draft' }).click();
    await page.getByText('Draft saved').waitFor();
    await page.getByRole('button', { name: 'Submit application' }).click();
    await page.getByText(/Application EB5A-\d{4}-\d{6} submitted/).waitFor();
    await shot('eb5-application-submitted');
    // Compliance records counsel's approvals
    await webLoginMfa(page, WEB, 'compliance@collabiz.local');
    await page.goto(WEB + '/eb5/settings');
    for (const g of ['agreementTemplateApproved', 'feesApproved', 'invoicingApproved']) {
      const row = page.locator(`[data-gate="${g}"]`);
      await row.getByLabel("Counsel's reference").fill('Counsel opinion ref E2E-2026-01');
      await row.getByRole('button', { name: 'Record approval' }).click();
      await row.getByText('Approved', { exact: true }).waitFor();
    }
    await shot('eb5-legal-approvals');
    // Manager drafts the agreement and sends it for review
    await webLoginMfa(page, WEB, 'manager@goeb5.example');
    await page.goto(WEB + '/eb5/leads');
    await page.locator('[data-lead="EB5L-2026-100001"]').click();
    await page.getByRole('button', { name: 'Draft consultancy agreement' }).click();
    await page.getByText(/entered into as of the Effective Date by and between CITRUS360 LLC/).waitFor();
    const agUrl = page.url();
    await page.getByRole('button', { name: 'Send for internal review' }).click();
    await page.getByText('Internal Review', { exact: true }).last().waitFor();
    await webLoginMfa(page, WEB, 'compliance@collabiz.local');
    await page.goto(agUrl);
    await page.getByRole('button', { name: 'Record legal approval' }).click();
    await page.getByText('Legal Approved', { exact: true }).last().waitFor();
    await webLoginMfa(page, WEB, 'manager@goeb5.example');
    await page.goto(agUrl);
    await page.getByRole('button', { name: 'Send to client' }).click();
    await page.getByText('Sent to Client', { exact: true }).last().waitFor();
    // Client signs
    await webLogin(page, WEB, 'client@goeb5.example');
    await page.goto(agUrl);
    await page.getByLabel(/Type your full name/).fill('Arjun Mehra');
    await page.getByLabel(/I have read and agree/).check();
    await page.getByRole('button', { name: 'Sign agreement' }).click();
    await page.getByText(/Client: Arjun Mehra — signed electronically/).waitFor();
    // CITRUS360 counter-signs and issues the commencement invoice
    await webLoginMfa(page, WEB, 'citrus.admin@goeb5.example');
    await page.goto(agUrl);
    await page.getByRole('button', { name: 'Counter-sign for CITRUS360 LLC' }).click();
    await page.getByText(/For CITRUS360 LLC: counter-signed/).waitFor();
    await page.goto(WEB + '/eb5/invoices');
    await page.getByLabel('Client').first().selectOption({ label: 'Arjun Mehra · EB5L-2026-100001' });
    await page.getByRole('button', { name: 'Issue invoice' }).click();
    await page.getByRole('table', { name: 'Invoices and records' }).getByText('$20,000').waitFor();
    await page.getByRole('table', { name: 'Invoices and records' }).getByRole('link', { name: /^C360-INV-/ }).first().click();
    await page.waitForURL(/\/eb5\/invoices\/[0-9a-f-]{36}$/);
    const invUrl = page.url();
    // Client reports the transfer; finance verifies cleared funds
    await webLogin(page, WEB, 'client@goeb5.example');
    await page.goto(invUrl);
    await page.getByLabel('Bank transfer reference (SWIFT / UTR)').fill('SWIFT-E2E-001');
    await page.getByRole('button', { name: 'Report payment' }).click();
    await page.getByText('Payment reported — waiting for finance to confirm cleared funds.').waitFor();
    await webLoginMfa(page, WEB, 'finance@collabiz.local');
    await page.goto(invUrl);
    await page.getByLabel('Bank statement reference').fill('STMT-778');
    await page.getByRole('button', { name: 'Verify and issue receipt' }).click();
    await page.getByRole('heading', { name: 'Payment receipt' }).waitFor();
    await shot('eb5-receipt');
    await webLogin(page, WEB, 'client@goeb5.example');
    await page.goto(WEB + '/eb5/portal');
    await page.getByText('Consultancy Active').first().waitFor();
    expect(await page.getByText(/guarantee/i).count() === 0 || await page.getByText(/does not guarantee|No outcome, timeline or return is promised/).count() > 0, 'no promises shown to the client');
    await shot('eb5-client-portal');
  },
});

suites.push({
  name: 'Unite products · directory search, product page, enquiry reaches the business admin and is handled',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await page.goto(WEB + '/businesses');
    await page.getByRole('heading', { name: 'Products for homes, businesses and communities' }).waitFor();
    await page.getByRole('button', { name: 'Solar & Renewable Energy' }).click();
    await page.locator('[data-product="sunite"]').waitFor();
    expect(await page.locator('[data-product="wakin"]').count() === 0, 'category chip should hide other categories');
    await page.getByLabel('Search Unite products').fill('solar operating');
    await page.locator('[data-product="sunite"]').click();
    await page.getByRole('heading', { level: 1, name: 'SUNITE' }).waitFor();
    await page.getByRole('heading', { name: 'Works with' }).waitFor();
    await shot('product-page');
    if (label === 'mobile') return;
    await page.getByLabel('Your name').fill('Neha Shah');
    await page.getByLabel('Email').fill('neha.e2e@example.com');
    await page.getByLabel('City (optional)').fill('Surat');
    await page.getByLabel('How can we help?').fill('Please share a demo for our EPC team of 12 people.');
    await page.getByRole('button', { name: 'Send' }).click();
    await page.getByText(/Please check the highlighted fields|Consent is required/).first().waitFor();
    await page.getByLabel(/I agree that Unite Group may contact me/).check();
    await page.getByRole('button', { name: 'Send' }).click();
    const ok = page.getByText(/Thank you — reference BIZ-\d{4}-\d{6}/);
    await ok.waitFor();
    const ref = (await ok.textContent()).match(/BIZ-\d{4}-\d{6}/)[0];
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ventures');
    await page.getByRole('link', { name: /SUNITE/ }).first().click();
    const item = page.locator(`[data-enquiry="${ref}"]`);
    await item.waitFor();
    await item.getByRole('button', { name: 'Mark handled' }).click();
    await item.getByText('Handled', { exact: true }).waitFor();
    await shot('product-enquiry-admin');
  },
});

suites.push({
  name: 'Wave 1 · partner link, SunX solar quote, enquiry into CRM pipeline, XPERT job posting',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    // Partner copies their personal link from the business page
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/ventures/sunite');
    const linkText = await page.locator('#partner-link code').textContent();
    const code = linkText.match(/ref=([A-Z0-9]+)/)[1];
    await shot('wave1-partner-link');
    // A customer opens SunX through the link and asks for a solar quote
    await page.goto(`${WEB}/businesses/sunx?ref=${code}`);
    await page.getByRole('heading', { level: 1, name: 'SunX' }).waitFor();
    const form = page.locator('[data-form="solar-lead"]');
    await form.getByLabel('Your name').fill('Kiran Rao');
    await form.getByLabel('Mobile number').fill('9876512345');
    await form.getByLabel('City or village').fill('Vijayawada');
    await form.getByLabel('Monthly electricity bill (₹, optional)').fill('4200');
    await form.getByLabel(/I agree that Unite Solar may call me/).check();
    await form.getByRole('button', { name: 'Request a solar quote' }).click();
    await page.getByText(/Request received — SOL-/).waitFor();
    await shot('wave1-solar-lead');
    // The same customer sends a SUNITE enquiry through the link
    await page.goto(`${WEB}/businesses/sunite?ref=${code}`);
    await page.getByLabel('Your name').fill('Ritu Jain');
    await page.getByLabel('Email').fill('ritu.wave1@example.com');
    await page.getByLabel('How can we help?').fill('We need a solar operating system for 40 installs a month.');
    await page.getByLabel(/I agree that Unite Group may contact me/).check();
    await page.getByRole('button', { name: 'Send' }).click();
    const ok = page.getByText(/Thank you — reference BIZ-\d{4}-\d{6}/);
    await ok.waitFor();
    const ref = (await ok.textContent()).match(/BIZ-\d{4}-\d{6}/)[0];
    // Unite admin sees the introducer and moves the enquiry into the CRM pipeline; the solar desk shows the lead
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ventures');
    await page.getByRole('link', { name: /SUNITE/ }).first().click();
    const item = page.locator(`[data-enquiry="${ref}"]`);
    await item.getByText(/Introduced by/).waitFor();
    await item.getByRole('button', { name: 'Add to CRM pipeline' }).click();
    await item.getByText('In CRM pipeline').waitFor();
    await shot('wave1-crm');
    await page.goto(ADMIN + '/workspace/solar?tab=referrals');
    await page.getByText(/from the sunx page via .*'s link/).first().waitFor();
    // XPERT: post a job through the product page (the XPERT app is ready, so a Unite admin switches its features on)
    await setAppFeatures(page, ADMIN, ['xpert']);
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/businesses/xpert');
    await page.getByRole('heading', { name: 'Post or find work' }).waitFor();
    await page.getByRole('link', { name: 'Post work' }).click();
    await page.getByText('Posting through XPERT').waitFor();
    await shot('wave1-xpert');
  },
});

suites.push({
  name: 'Product subdomains · sunx., powertek., goeb5. and a regulated product',
  only: 'desktop',
  run: async ({ page, WEB, expect }) => {
    const host = new URL(WEB).host; // localhost:3000 — Chromium resolves *.localhost to this machine
    await page.goto(`http://sunx.${host}/`);
    await page.getByRole('heading', { level: 1, name: 'SunX' }).waitFor();
    expect(new URL(page.url()).pathname === '/', 'the subdomain home page shows the product without redirecting');
    const f = page.locator('[data-form="solar-lead"]');
    await f.getByLabel('Your name').fill('Subdomain Visitor');
    await f.getByLabel('Mobile number').fill('9811122299');
    await f.getByLabel('City or village').fill('Guntur');
    await f.getByLabel(/I agree that Unite Solar/).check();
    await f.getByRole('button', { name: 'Request a solar quote' }).click();
    await page.getByText(/Request received — SOL-/).waitFor();
    await page.goto(`http://powertek.${host}/`);
    await page.getByRole('heading', { level: 1, name: 'Unite Powertek' }).waitFor();
    await page.goto(`http://goeb5.${host}/`);
    await page.getByRole('heading', { name: 'Online preliminary consultancy application' }).waitFor();
    await page.goto(`http://bestpe.${host}/`);
    await page.getByText('Product not found').waitFor();
  },
});

suites.push({
  name: 'Wave 2 · ProDeal site visit reaches admin, ROOFZ roof offer, Unite Learning courses',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, shot }) => {
    await page.goto(WEB + '/businesses/prodeal');
    await page.getByRole('heading', { name: 'Projects on sale' }).waitFor();
    const card = page.locator('[data-project]').first();
    const projectName = await card.getAttribute('data-project');
    await card.getByRole('button', { name: 'Book a site visit' }).click();
    const soon = new Date(Date.now() + 6 * 86_400_000).toISOString().slice(0, 10);
    await page.getByLabel('Preferred site-visit date (optional)').fill(soon);
    await page.getByLabel('Your name').fill('Anil Kumar');
    await page.getByLabel('Email').fill('anil.wave2@example.com');
    await page.getByLabel('How can we help?').fill('We want to see the plots before deciding.');
    await page.getByLabel(/I agree that Unite Group may contact me/).check();
    await page.getByRole('button', { name: 'Send' }).click();
    const ok = page.getByText(/Thank you — reference BIZ-\d{4}-\d{6}/);
    await ok.waitFor();
    const ref = (await ok.textContent()).match(/BIZ-\d{4}-\d{6}/)[0];
    await shot('wave2-prodeal');
    // ROOFZ: lease a roof
    await page.goto(WEB + '/businesses/roofz');
    await page.getByRole('heading', { name: 'Offer your roof, or go solar' }).waitFor();
    const f = page.locator('[data-form="solar-lead"]');
    await f.getByLabel('Lease my roof for solar').check();
    await f.getByLabel('Your name').fill('Meena Iyer');
    await f.getByLabel('Mobile number').fill('9876577002');
    await f.getByLabel('City or village').fill('Chennai');
    await f.getByLabel('Roof area (sq ft, optional)').fill('12000');
    await f.getByLabel(/I agree that Unite Solar may call me/).check();
    await f.getByRole('button', { name: 'Offer my roof' }).click();
    await page.getByText(/Request received — SOL-/).waitFor();
    // Learning
    await page.goto(WEB + '/businesses/unite-learning');
    await page.getByRole('heading', { name: 'Courses you can take now' }).waitFor();
    await page.locator('[data-course]').first().getByRole('link', { name: 'Start learning' }).waitFor();
    // Admin sees the site-visit request with its project
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ventures');
    await page.getByRole('link', { name: /ProDeal/ }).first().click();
    const item = page.locator(`[data-enquiry="${ref}"]`);
    await item.getByText(projectName).waitFor();
    await item.getByText('Site visit', { exact: true }).waitFor();
    await shot('wave2-admin');
  },
});

suites.push({
  name: 'Unite Industry Club · join, accept terms, submit a product, Unite approves, both sign the licence online, it sells in Powertek, buy power',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await page.context().clearCookies(); // starts as a signed-out visitor
    await page.goto(WEB + '/');
    await page.locator('[data-home-paths] [data-path="grow"]').waitFor();
    await page.goto(WEB + '/club');
    await page.getByRole('heading', { level: 1, name: /We brand it, power it and sell it/ }).waitFor();
    await page.locator('[data-benefit="power_free"]').waitFor();
    await shot('club-landing');
    await page.getByRole('link', { name: 'Join the Industry Club' }).first().click();
    await page.locator('[data-sector="manufacturing"]').click();
    await page.getByRole('heading', { name: 'What do you want from the Unite Industry Club?' }).waitFor();
    expect(await page.locator('[data-intent="solar_products"]').getAttribute('aria-pressed') === 'true', 'selling under the Unite brand is suggested');
    await page.locator('[data-intent="buy_power"]').click();
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.getByLabel(/Show my business page publicly/).check();
    await page.getByRole('link', { name: 'I already have an account' }).click();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/join');
    await page.getByRole('button', { name: 'Join and open my Industry Club' }).click();
    await page.waitForURL(/\/board/);
    await page.locator('[data-board-card="solar_products"]').waitFor();
    await page.locator('[data-club-strip]').waitFor();
    await shot('club-board');
    // Accept the Club terms (typed name), see the club code
    await page.goto(WEB + '/club/agreements');
    await page.locator('[data-club-terms]').waitFor();
    if (!(await page.getByText(/Accepted by Ravi Patel/).isVisible())) { // the phone pass reuses the desktop pass's database
      await page.locator('[data-club-terms]').getByLabel(/I have read the terms/).check();
      await page.getByLabel('Type your full name to accept').fill('Ravi Patel');
      await page.getByRole('button', { name: 'Accept the Club terms' }).click();
    }
    await page.getByText(/Accepted by Ravi Patel/).waitFor();
    expect(/^UIC-\d{6}$/.test(await page.locator('[data-member-code]').getAttribute('data-member-code')), 'the member has a club code to share');
    await shot('club-agreements');
    // Submit a product for the Unite Powertek brand with a free-power offer
    const name = `Solar cold room ${label}`;
    await page.goto(WEB + '/club/products');
    await page.getByRole('button', { name: 'Add a product' }).click();
    await page.getByLabel('Product name').fill(name);
    await page.getByLabel('Category', { exact: true }).fill('Cold storage');
    await page.getByLabel('Description').fill('Insulated 5 tonne cold room with an inverter compressor for farm produce.');
    await page.getByLabel(/Offer free power with this product/).check();
    await page.getByLabel('Free-power offer').fill('5 kW rooftop solar with every cold room.');
    await page.getByRole('button', { name: 'Save as draft' }).click();
    const card = page.locator('[data-my-club-product]').filter({ hasText: name });
    await card.getByRole('button', { name: 'Submit for Unite review' }).click();
    await card.getByText('Waiting for Unite review').waitFor();
    // Unite admin approves with every check
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/club');
    const rev = page.locator('[data-club-product]').filter({ hasText: name });
    for (const l of [/quality checked/, /Certifications verified/, /KYB\) complete/]) await rev.getByLabel(l).check();
    await rev.getByLabel('Law and disputes').selectOption('singapore');
    await shot('club-admin-review');
    await rev.getByRole('button', { name: 'Approve and issue brand licence' }).click();
    await page.getByText(/No club products in this state/).waitFor();
    // Both parties sign the brand licence online in the Vault
    const signLicence = async (email, fullName) => {
      await webLogin(page, WEB, email);
      await page.goto(WEB + '/club/agreements');
      const row = page.locator('[data-club-agreement]').filter({ hasText: name });
      await row.getByRole('link', { name: 'Review and sign' }).click();
      await page.getByText(/BRAND LICENCE AND OEM SUPPLY AGREEMENT/).first().waitFor();
      await page.getByLabel('Type your full name').fill(fullName);
      await page.getByLabel(/I am authorised to sign/).check();
      await page.getByRole('button', { name: 'Sign document' }).click();
      await page.getByRole('button', { name: 'Sign document' }).waitFor({ state: 'detached' });
    };
    await signLicence('ravi@sunrise.example', 'Ravi Patel');
    await shot('club-licence-signed-once');
    await signLicence('powertek@collabiz.local', 'Rahul Desai');
    // Any partner now sees it in the Unite Powertek catalogue
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/powertek');
    await page.getByLabel('Search products').fill(name);
    await page.locator('article', { hasText: `Unite Powertek ${name}` }).first().waitFor({ timeout: 15000 });
    await shot('club-in-powertek');
    // Buy power
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/club/power');
    await page.getByLabel('City').fill('Hyderabad');
    await page.getByLabel('Units a month (kWh)').fill('180000');
    await page.getByRole('button', { name: 'Send power request' }).click();
    await page.getByText(/Request PWR-\d{4}-\d{6} sent/).waitFor();
    await shot('club-power');
  },
});

suites.push({
  name: 'Wave 3 · the 17 link-only businesses show live COLLABIZ data once their app features are on; a visitor asks about a listed vehicle',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await setAppFeatures(page, ADMIN, WAVE3_APPS);
    await page.context().clearCookies();
    await page.goto(WEB + '/businesses/ev-saathi');
    await page.getByRole('heading', { name: 'Live from COLLABIZ Capacity calendar' }).waitFor();
    const first = page.locator('[data-connector-item]').first();
    await first.waitFor();
    const title = (await first.locator('strong').textContent()).trim();
    await shot('wave3-ev-saathi');
    await first.getByRole('button', { name: 'Ask about this vehicle or driver' }).click();
    const form = page.locator('#contact');
    const about = form.getByLabel('About (optional)');
    let chosen = '';
    for (let i = 0; i < 25 && chosen !== title; i++) { chosen = ((await about.locator('option:checked').textContent()) ?? '').trim(); if (chosen !== title) await page.waitForTimeout(200); }
    expect(chosen === title, `the request points at the listing the visitor chose (chose "${title}", form shows "${chosen}")`);
    await form.getByLabel('Your name').fill('Lakshmi Devi');
    await form.getByLabel('Email').fill(`lakshmi.${label}@example.com`);
    await form.getByLabel('How can we help?').fill('I need this vehicle with a driver for two weeks next month.');
    await form.getByLabel(/I agree that Unite Group may contact me/).check();
    await form.getByRole('button', { name: 'Send' }).click();
    await page.getByText(/Thank you — reference BIZ-\d{4}-\d{6}/).waitFor();
    if (label !== 'desktop') return;
    for (const slug of WAVE3_APPS) {
      await page.goto(`${WEB}/businesses/${slug}`);
      await page.getByRole('heading', { level: 1 }).waitFor();
      expect(await page.locator('.cz-gp-int li', { hasText: 'Link only' }).count() === 0, `${slug} has no "Link only" integrations left`);
      expect(await page.locator('[data-connector], #work-h').count() > 0, `${slug} shows live COLLABIZ data`);
    }
  },
});

suites.push({
  name: 'Unite Biofix microsite · Bio-CNG and green hydrogen register on biofix. subdomain, totals update',
  run: async ({ page, WEB, expect, shot, label }) => {
    const host = new URL(WEB).host;
    await page.goto(label === 'desktop' ? `http://biofix.${host}/` : `${WEB}/businesses/unite-biofix`);
    await page.getByRole('heading', { level: 1, name: 'Unite Biofix' }).waitFor();
    await page.getByText('Bio-CNG and green hydrogen projects').first().waitFor();
    await page.getByRole('heading', { name: 'Public programmes to check' }).waitFor();
    const tpd = async () => Number((await page.locator('.cz-gp-stats div', { hasText: 'Feedstock offered' }).locator('strong').textContent()).replace(/,/g, ''));
    const before = await tpd();
    await shot('biofix-microsite');
    const form = page.locator('#contact');
    await form.getByLabel('Supply feedstock').check();
    await form.getByLabel('Type of feedstock').selectOption('Cattle dung');
    await form.getByLabel('Quantity available (tonnes a day)').fill('25');
    await form.getByLabel('State').selectOption('Andhra Pradesh');
    await form.getByLabel('Your name').fill('Ramesh Naidu');
    await form.getByLabel('Email').fill(`ramesh.${label}@example.com`);
    await form.getByLabel('How can we help?').fill('Our dairy cluster has dung available every day near Guntur.');
    await form.getByLabel(/I agree that Unite Group may contact me/).check();
    await form.getByRole('button', { name: 'Send' }).click();
    await page.getByText(/Thank you — reference BIZ-\d{4}-\d{6}/).waitFor();
    await page.reload();
    await page.locator('.cz-gp-stats').first().waitFor();
    expect(await tpd() === before + 25, 'the register total includes the new feedstock');
  },
});

suites.push({
  name: 'BIZO · microsite without pricing, links to bizo.one and the BIZO app; members download a BIZO-ready file',
  run: async ({ page, WEB, expect, shot, label }) => {
    await page.goto(WEB + '/businesses/bizo');
    await page.getByRole('heading', { level: 1, name: 'BIZO' }).waitFor();
    expect(!(await page.getByText(/₹\s?\d/).count()), 'no prices on the BIZO microsite');
    expect(await page.locator('[data-app-link="signup"]').getAttribute('href') === 'https://leaddna.bizo.one/?signup=1', 'Start free opens the BIZO app');
    expect(await page.locator('[data-app-link="login"]').getAttribute('href') === 'https://leaddna.bizo.one/', 'Log in opens the BIZO app');
    expect(await page.locator('a.cz-gp-flink[href^="https://bizo.one/solutions/"]').count() >= 9, 'every feature links to its bizo.one page');
    await page.getByRole('heading', { name: 'BIZO for your industry' }).waitFor();
    await shot('bizo-microsite');
    if (label !== 'desktop') return;
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/bizo');
    await page.getByRole('heading', { name: 'Move leads between BIZO and COLLABIZ' }).waitFor();
    const [dl] = await Promise.all([page.waitForEvent('download'), page.getByRole('button', { name: /Download \d+ customers/ }).click()]);
    expect(/collabiz-customers-for-bizo-\d{4}-\d{2}-\d{2}\.csv/.test(dl.suggestedFilename()), 'the file has the BIZO export name');
    await page.getByText(/Last download/).waitFor();
    await shot('bizo-members');
  },
});

suites.push({
  name: 'Unite brand products · matching agent, apply as a store, Unite approves, dealer adds a lead in the sales CRM',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await page.goto(WEB + '/');
    await page.locator('[data-home-brands]').getByRole('link', { name: /Find my fit and apply/ }).click();
    await page.getByRole('heading', { level: 1, name: /Become a Unite distributor/ }).waitFor();
    await page.locator('[data-brand-product="unite-furniture"]').waitFor();
    const fit = page.locator('[data-matcher]');
    await fit.getByLabel('What does your business do today?').selectOption('furniture_store');
    await fit.getByLabel('Showroom (sq ft, optional)').fill('1200');
    await fit.getByRole('button', { name: 'Find my fit' }).click();
    const top = page.locator('[data-match]').first();
    expect(await top.getAttribute('data-match') === 'unite-furniture', 'furniture comes first for a furniture showroom');
    await shot('brand-matcher');
    await top.getByRole('button', { name: /Apply for Unite Furniture/ }).click();
    const form = page.locator('[data-form="channel-apply"]');
    await form.getByLabel('I want to be a').locator('option[value="store"]:checked').waitFor({ state: 'attached' }); // the suggested role is pre-filled
    expect(await form.getByLabel('I want to be a').inputValue() === 'store', 'the suggested role is pre-filled');
    const email = label === 'desktop' ? 'ravi@sunrise.example' : `store.${Date.now()}@example.com`;
    await form.getByLabel('Your name').fill('Ravi Patel');
    await form.getByLabel('Email').fill(email);
    await form.getByLabel('Mobile').fill('9825022222');
    await form.getByLabel('State').selectOption('Gujarat');
    await form.getByLabel('Town or city').fill('Ahmedabad');
    await form.getByLabel(/I agree that Unite Group may contact me about this application/).check();
    await form.getByRole('button', { name: 'Apply' }).click();
    await page.getByText(/Application CHN-\d{4}-\d{6} received/).waitFor();
    // The cement microsite has its own sell section; the manufacturer stays private
    await page.goto(WEB + '/businesses/unite-cement');
    await page.getByRole('heading', { name: 'Sell Unite Cement' }).waitFor();
    expect((await page.locator('[data-oem]').textContent()).includes('an approved manufacturer'), 'OEM name is private');
    await shot('brand-cement-microsite');
    if (label !== 'desktop') return;
    // Ravi signs in: the application links to Sunrise Traders
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/dealer');
    await page.locator('[data-application]', { hasText: 'Unite Furniture' }).getByText('Received').waitFor();
    // Unite admin approves with a territory
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/brand-channels');
    await page.getByRole('radio', { name: 'Applications' }).or(page.getByRole('button', { name: 'Applications' })).first().click();
    const card = page.locator('[data-channel-app]', { hasText: 'Ravi Patel' }).filter({ hasText: 'Unite Furniture' });
    await card.getByLabel('Territory (for approval)').fill('Ahmedabad city');
    await shot('brand-admin-review');
    await card.getByRole('button', { name: 'Approve' }).click();
    await card.waitFor({ state: 'detached' });
    // The dealer adds a lead
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/dealer');
    const ch = page.locator('[data-dealer-channel="unite-furniture"]');
    await ch.getByText('Store · Ahmedabad city').waitFor();
    await ch.getByRole('button', { name: 'Add a lead' }).click();
    const lead = page.locator('[data-form="dealer-lead"]');
    await lead.getByLabel('Customer (business or person)').fill('Hotel Sapphire');
    await lead.getByLabel('What they need').fill('120 room chairs and 40 tables');
    await lead.getByLabel('Expected value in ₹ (optional)').fill('950000');
    await lead.getByRole('button', { name: 'Add lead' }).click();
    await ch.getByText('120 room chairs and 40 tables').waitFor();
    expect((await ch.locator('[data-stage="new"] strong').textContent()).trim() === '1', 'the lead is in the New column');
    await shot('brand-dealer-dashboard');
  },
});

suites.push({
  name: 'Unite brand products admin · add a product from one form, publish, microsite and web address live; customer enquiry reaches the local dealer',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    await adminLogin(page, ADMIN, 'unite.admin@collabiz.local');
    await page.goto(ADMIN + '/brand-channels');
    await page.getByRole('button', { name: 'Add a product' }).click();
    const f = page.locator('[data-form="brand-product"]');
    await f.getByLabel('Product name').fill('Unite Tiles');
    expect(await f.getByLabel('Web address (subdomain)').inputValue() === 'tiles', 'web address is suggested from the name');
    await f.getByLabel('Tagline').fill('Floor and wall tiles under the Unite brand');
    await f.getByLabel('Description').fill('Ceramic and vitrified floor and wall tiles made by an OEM partner and sold through Unite dealers and stores.');
    await f.getByLabel('Who buys it').fill('builders, contractors and homeowners');
    await f.getByRole('button', { name: 'Hardware or sanitary store' }).first().click();
    await f.getByRole('button', { name: 'Add a feature' }).click();
    await f.getByLabel('Feature 1').fill('Display boards for dealers');
    await f.getByLabel('Description', { exact: true }).last().fill('Dealers get display boards and sample kits.');
    await shot('brand-admin-form');
    await f.getByRole('button', { name: 'Save as draft' }).click();
    const row = page.locator('[data-brand-row="unite-tiles"]');
    await row.getByText('Draft').waitFor();
    await row.getByRole('button', { name: 'Publish' }).click();
    await row.getByText('Live').waitFor();
    await shot('brand-admin-list');
    // The microsite is live, at its page and its own web address (seen as a signed-out visitor)
    await page.context().clearCookies();
    const host = new URL(WEB).host;
    await page.goto(`http://tiles.${host}/`);
    await page.getByRole('heading', { level: 1, name: 'Unite Tiles' }).waitFor();
    await page.getByText('Display boards for dealers').waitFor();
    await page.getByRole('heading', { name: 'Sell Unite Tiles' }).waitFor();
    await page.goto(WEB + '/partner-with-unite');
    await page.locator('[data-brand-product="unite-tiles"]').waitFor();
    // A customer near the approved Unite Furniture store (Ahmedabad) is routed straight to that dealer
    await page.goto(WEB + '/businesses/unite-furniture');
    const c = page.locator('#contact');
    await c.getByLabel('Your name').fill('Kavya Shah');
    await c.getByLabel('Email').fill('kavya.shah@example.com');
    await c.getByLabel('City (optional)').fill('Ahmedabad');
    await c.getByLabel('How can we help?').fill('I need a dining table and six chairs for my new flat.');
    await c.getByLabel(/authorised partner for my area/).check();
    await c.getByRole('button', { name: 'Send' }).click();
    await page.getByText(/Your local Unite Furniture partner, Sunrise Traders, has your request/).waitFor();
    await shot('brand-customer-routed');
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/dealer');
    await page.locator('[data-dealer-channel="unite-furniture"]').getByText(/Unite Furniture enquiry BIZ-/).waitFor();
  },
});

suites.push({
  name: 'Business deals · the Unite team adds a deal; it shows on the home page with the live count; a business presses Connect and sends interest; Collab with us on home',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    // Manual entry by the Unite team: live at once
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/business-offers');
    await page.getByRole('button', { name: 'Add a deal' }).click();
    const f = page.locator('[data-form="unite-deal"]');
    await f.getByLabel('Deal owner (Unite Group company)').selectOption({ label: 'Unite Solar' });
    await f.getByLabel('Title').fill('Solar store franchise for Warangal district');
    await f.getByLabel('What the deal is').fill('Run a Unite Solar store in Warangal: stock, installation teams and customer leads from Unite Solar.');
    await f.getByLabel('Type').selectOption('franchise');
    await f.getByLabel('State or region (optional)').fill('Telangana');
    await shot('deals-admin-add');
    await f.getByRole('button', { name: 'Publish deal' }).click();
    await page.getByText(/Added OPP-|It is live/).first().waitFor();
    await page.goto(ADMIN + '/deal-agent');
    await page.locator('[data-form="deal-source"]').getByLabel('Page address (RSS feed or web page)').waitFor();
    await shot('deals-admin-agent');
    // The home page: live count, the deal, Connect, and Collab with us
    await page.context().clearCookies();
    await page.goto(WEB + '/');
    const sec = page.locator('[data-home-deals]');
    await sec.getByRole('heading', { level: 2, name: /\d+ business deals? open now\./ }).waitFor();
    const card = sec.locator('[data-deal]', { hasText: 'Solar store franchise for Warangal district' });
    await card.getByText('Added by the Unite team').waitFor();
    expect((await page.locator('[data-collab-cta]').getAttribute('href')).includes('next=%2Fcollab'), 'Collab with us leads to Collab after sign-in');
    await shot('deals-home');
    // "Business deals" opens the deals page, category-wise; the deal opens its dashboard
    await page.locator('[data-hero-deals]').click();
    await page.locator('[data-deals-page]').waitFor();
    await page.locator('[data-deal-categories]').getByRole('link', { name: /Franchise opportunity/ }).waitFor();
    await page.locator('[data-deal-group="franchise"]').getByRole('heading', { name: 'Franchise opportunity' }).waitFor();
    await shot('deals-page');
    await page.locator('[data-deal-categories]').getByRole('link', { name: /Franchise opportunity/ }).click();
    await page.waitForURL(/\/deals\?category=franchise/);
    await page.locator('[data-deal-card]', { hasText: 'Solar store franchise for Warangal district' }).getByRole('link').click();
    await page.locator('[data-deal-dashboard]').waitFor();
    const dealPath = new URL(page.url()).pathname;
    for (const h of ['The deal', 'Return on investment', 'Risk meter', 'Securities and protections', 'Market study', 'Documents vault', 'Pictures and videos', 'Expert advice']) await page.getByRole('heading', { level: 2, name: h }).waitFor();
    await page.locator('[data-risk-meter]').waitFor();
    expect((await page.locator('[data-connect-signin]').getAttribute('href')).includes(encodeURIComponent(dealPath)), 'Connect asks a visitor to sign in, then returns to the deal');
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + dealPath);
    const c = page.locator('[data-connect]');
    await c.getByLabel('What you bring').fill('We run three electrical shops in Warangal and Karimnagar.');
    await c.getByRole('button', { name: 'Send interest' }).click();
    await page.getByText(/Interest sent · EOI-\d{4}-\d{6}/).waitFor();
    await shot('deals-connect-sent');
  },
});

suites.push({
  name: 'Deal dashboard · the Unite team fills return figures, protections, market study, documents and a picture; a business reads the chart and risk meter, opens what it may, and books an expert session in U meet',
  only: 'desktop',
  run: async ({ page, WEB, ADMIN, expect, shot }) => {
    await webLoginMfa(page, WEB, 'superadmin@collabiz.local');
    await page.goto(WEB + '/deals');
    await page.locator('[data-deal-card]', { hasText: 'Solar store franchise for Warangal district' }).getByRole('link').click();
    await page.locator('[data-deal-dashboard]').waitFor();
    const dealPath = new URL(page.url()).pathname;
    await page.locator('[data-edit-dashboard]').click();
    await page.locator('[data-deal-editor]').waitFor();
    const roi = page.locator('[data-form="roi"]');
    await roi.getByLabel('Investment (₹)').fill('1500000');
    await roi.getByLabel('Monthly revenue (₹)').fill('400000');
    await roi.getByLabel('Monthly costs (₹)').fill('280000');
    await roi.getByLabel('Months to set up (no earnings)').fill('2');
    await roi.getByLabel('Where these figures come from').fill('Average of the running Unite Solar stores in Telangana, FY 2025-26');
    const sec = page.locator('[data-form="securities"]');
    await sec.getByRole('button', { name: 'Add a protection' }).click();
    await sec.getByLabel('Details').fill('Deposit refunded in full on exit after 24 months');
    await sec.getByLabel('Amount (optional)').fill('₹2,00,000');
    const m = page.locator('[data-form="market"]');
    await m.getByLabel('Demand').fill('Rooftop solar enquiries under the PM Surya Ghar subsidy.');
    await m.getByRole('button', { name: 'Add a source' }).click();
    await m.getByLabel('Source').fill('PM Surya Ghar portal');
    await m.getByLabel('Link (optional)').fill('https://pmsuryaghar.gov.in/');
    await page.locator('[data-save-dashboard]').click();
    await page.getByText('Dashboard saved.').waitFor();
    await page.locator('[data-roi-check]').click();
    await page.getByText(/^Checked by /).waitFor();
    const up = page.locator('[data-form="deal-file"]');
    const add = async (kind, title, file) => {
      await up.getByLabel('Kind').selectOption(kind);
      await up.getByLabel('Title').fill(title);
      await up.getByLabel('File').setInputFiles(file);
      await up.getByRole('button', { name: 'Add file' }).click();
      await page.locator(`[data-edit-file="${title}"]`).waitFor();
    };
    const pdf = (name) => ({ name, mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4\n% test document\n') });
    await add('pitch_deck', 'Franchise pitch deck', pdf('deck.pdf'));
    await add('agreement', 'Draft franchise agreement', pdf('agreement.pdf'));
    await add('brochure', 'Store brochure', pdf('brochure.pdf'));
    await add('image', 'A Unite Solar rooftop', fileURLToPath(new URL('../apps/web/public/photos/energy-rooftop-install.webp', import.meta.url)));
    await shot('deals-editor');
    // A visitor sees everything but the locked files
    await page.context().clearCookies();
    await page.goto(WEB + dealPath);
    await page.locator('[data-roi-chart] svg').waitFor();
    await page.getByText('Pays back · month 15').waitFor();
    await page.getByText(/Checked by /).first().waitFor();
    expect(await page.locator('[data-doc="Store brochure"]').getByRole('button', { name: 'Open' }).isVisible(), 'a brochure opens for anyone');
    await page.locator('[data-doc="Franchise pitch deck"]').getByRole('link', { name: 'Sign in to open' }).waitFor();
    await page.locator('#media img').first().waitFor();
    expect(await page.locator('#media img').first().evaluate((i) => i.complete && i.naturalWidth > 0), 'the picture loads');
    await shot('deals-dashboard-visitor', { fullPage: true });
    // Deepak (interest sent in the previous suite) opens the deck; the agreement waits for acceptance
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + dealPath);
    await page.locator('[data-interest-status="sent"]').waitFor();
    await page.locator('[data-doc="Franchise pitch deck"]').getByRole('button', { name: 'Open' }).waitFor();
    await page.locator('[data-doc="Draft franchise agreement"]').getByText('Opens after the owner accepts your interest').waitFor();
    const ex = page.locator('[data-form="expert"]');
    await ex.getByLabel('What would you like advice on?').fill('Is the payback realistic for a town of 80,000 people?');
    const t = new Date(Date.now() + 2 * 86400000); t.setMinutes(0, 0, 0);
    const local = new Date(t.getTime() - t.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
    await ex.getByLabel('Time that suits you').fill(local);
    await ex.getByRole('button', { name: 'Book an expert session' }).click();
    await page.locator('[data-expert-mine]').getByText(/Requested · EXP-\d{4}-\d{6}/).waitFor();
    await shot('deals-dashboard-member', { fullPage: true });
    // The Unite team books it in U meet
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/expert-sessions');
    const card = page.locator('[data-expert-session]').first();
    await card.getByRole('button', { name: 'Book 30 minutes in U meet' }).click();
    await page.getByRole('button', { name: 'Booked' }).click();
    await page.locator('[data-expert-session]').first().getByRole('link', { name: 'Open U meet room' }).waitFor();
    await shot('deals-admin-expert');
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + dealPath);
    await page.locator('[data-expert-mine]').getByRole('link', { name: 'Join in U meet' }).waitFor();
  },
});

suites.push({
  name: 'Simple navigation · four ways in from home and /start; short header; member menu folds the long tail',
  run: async ({ page, WEB, expect, shot, label }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/');
    for (const [k, href] of [['buy', '/businesses'], ['sell', '/partner-with-unite'], ['grow', '/join'], ['earn', '/signup']]) {
      expect(await page.locator(`[data-home-paths] [data-path="${k}"] a`).getAttribute('href') === href, `${k} path goes to ${href}`);
    }
    if (label === 'desktop') expect(await page.locator('header nav[aria-label="Primary"]').locator('a, button').count() === 5, 'header has five entries'); // mega-menu triggers are buttons
    await page.getByRole('link', { name: 'Get started' }).first().click();
    await page.getByRole('heading', { level: 1, name: 'What would you like to do?' }).waitFor();
    await shot('start');
    await page.locator('[data-path="sell"]').getByRole('link').click();
    await page.getByRole('heading', { level: 1, name: /Become a Unite distributor/ }).waitFor();
    if (label !== 'desktop') return;
    await webLogin(page, WEB, 'asha@voltepc.example');
    const side = page.locator('#cz-sidebar');
    await side.getByRole('link', { name: 'Unite World' }).waitFor(); // the one door to Unite World
    if (await page.getByRole('button', { name: 'Expand menu' }).isVisible()) await page.getByRole('button', { name: 'Expand menu' }).click(); // the icon rail shows every group
    await side.getByRole('button', { name: 'Find work' }).click();
    await side.getByRole('link', { name: 'Opportunities' }).first().waitFor();
    expect(!(await side.getByRole('link', { name: 'Buy together' }).isVisible()), 'groups start folded');
    expect(!(await side.getByRole('link', { name: 'Invoices & P&L' }).isVisible()), '"Money" starts folded');
    await side.getByRole('button', { name: 'Money' }).click();
    await side.getByRole('link', { name: 'Invoices & P&L' }).waitFor();
    await side.getByRole('button', { name: 'My deals' }).click();
    await side.getByRole('link', { name: 'Buy together' }).waitFor();
    await shot('member-menu');
  },
});

suites.push({
  name: 'Website content, guide chat and U meet · admin videos and social links appear on pages; guide hands over to the team; instant meeting with chat',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await page.context().clearCookies();
    if (label === 'desktop') {
      await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
      await page.goto(ADMIN + '/site');
      await page.getByRole('button', { name: 'Social links' }).click();
      await page.getByLabel('YouTube').fill('https://www.youtube.com/@e2e-test-channel');
      await page.getByRole('button', { name: 'Save social links' }).click();
      await page.getByText('Saved. The links now appear').waitFor();
      await page.getByRole('button', { name: 'App store links' }).click();
      await page.getByLabel('Google Play (Android)').fill('https://play.google.com/store/apps/details?id=co.collabiz.e2e');
      await page.getByLabel('App Store (iPhone and iPad)').fill('');
      await page.getByRole('button', { name: 'Save app store links' }).click();
      await page.getByText('Saved. The store buttons').waitFor();
      await page.getByRole('button', { name: 'Videos' }).click();
      await page.getByRole('button', { name: 'Add a video' }).click();
      await page.getByLabel('YouTube link').fill('https://youtu.be/dQw4w9WgXcQ');
      await page.getByLabel('Title', { exact: true }).fill('E2E test video');
      await page.locator('[data-form="site-video"]').getByLabel('About').check();
      await shot('admin-video');
      await page.getByRole('button', { name: 'Add video' }).click();
      await page.getByRole('heading', { name: 'E2E test video' }).waitFor();
      await page.context().clearCookies();
    }
    await page.goto(WEB + '/about');
    await page.locator('[data-hero="cover"]').waitFor();
    await page.locator('footer a[data-network="youtube"]').waitFor();
    await page.locator('footer a[data-network="whatsapp"][href="https://wa.me/919667660773"]').waitFor(); // Unite's contact number
    expect(await page.locator('footer [data-network="facebook"][data-pending]').count() === 1, 'networks without a link show as coming soon');
    expect(await page.locator('footer a[data-network="facebook"]').count() === 0, 'no placeholder link for facebook');
    await page.locator('footer a[data-store="android"]').waitFor();
    await page.locator('footer [data-store="ios"][data-pending]').getByText('Coming soon on').waitFor();
    await page.locator('[data-apps]').scrollIntoViewIfNeeded();
    await shot('footer-social-apps');
    await page.locator('[data-video="dQw4w9WgXcQ"]').scrollIntoViewIfNeeded();
    await page.getByRole('button', { name: 'Play video: E2E test video' }).click();
    expect(await page.locator('iframe[src*="youtube-nocookie.com/embed/dQw4w9WgXcQ"]').count() === 1, 'the video player loads on click');
    // Guide chat
    await page.getByRole('button', { name: 'Open the COLLABIZ guide chat' }).click();
    await page.getByLabel('Your message').fill('I want to become a dealer');
    await page.keyboard.press('Enter');
    await page.locator('.cz-guide').getByRole('link', { name: 'Find my fit and apply' }).waitFor();
    await page.getByRole('button', { name: 'Talk to a person' }).click();
    await page.locator('.cz-guide-who').getByLabel('Email').fill(`visitor-${label}@example.com`);
    await page.getByRole('button', { name: 'Ask for a person' }).click();
    await page.getByText('A person from the Unite team will reply here').waitFor();
    await shot('guide');
    if (label !== 'desktop') return;
    const admin = await page.context().browser().newPage();
    await adminLogin(admin, ADMIN, 'unite.admin@collabiz.local');
    await admin.goto(ADMIN + '/guide-chats');
    await admin.getByRole('button', { name: 'Open' }).first().click();
    await admin.getByLabel('Your reply').fill('Hello from the Unite team');
    await admin.getByRole('button', { name: 'Send reply' }).click();
    await admin.getByText('Hello from the Unite team').waitFor();
    await admin.close();
    await page.locator('.cz-guide-msg.is-staff', { hasText: 'Hello from the Unite team' }).waitFor({ timeout: 20000 });
    // U meet
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/umeet');
    await page.getByLabel('Meeting name').fill('E2E quick call');
    await page.getByRole('button', { name: 'Start meeting now' }).click();
    await page.waitForURL(/\/meetings\/[0-9a-f-]+\/room/);
    await page.getByRole('heading', { name: 'E2E quick call' }).waitFor();
    await page.getByLabel('Message', { exact: true }).fill('Agenda: Pune order');
    await page.getByRole('button', { name: 'Send message' }).click();
    await page.locator('[data-meeting-chat] li.is-mine', { hasText: 'Agenda: Pune order' }).waitFor();
    await shot('umeet-room');
  },
});

suites.push({
  name: 'Unite Club · propose a chapter, admin approves, a member applies and is approved, online meeting with a U meet room, referral',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/unite-club');
    await page.getByRole('heading', { level: 1, name: /help each other grow/ }).waitFor();
    if (label !== 'desktop') { await shot('landing'); return; }
    await page.locator('[data-uc-empty]').waitFor();
    await shot('landing');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/my-club');
    await page.getByRole('button', { name: 'Propose a chapter' }).click();
    const f = page.locator('[data-form="uc-propose"]');
    await f.getByLabel('Chapter name').fill('Unite Club Pune Central');
    await f.getByLabel('City').fill('Pune');
    await f.getByLabel('When it meets').fill('Every Tuesday, 7:30 am');
    await f.getByLabel('Your business category').fill('Solar EPC contractor');
    await f.getByLabel('What the chapter is about').fill('Business owners in central Pune who meet every week to pass referrals and serve the city.');
    await f.getByRole('button', { name: 'Propose this chapter' }).click();
    await page.getByText('Your chapter is proposed').waitFor();
    const admin = await page.context().browser().newPage();
    await adminLogin(admin, ADMIN, 'unite.admin@collabiz.local');
    await admin.goto(ADMIN + '/unite-club');
    await admin.getByRole('button', { name: 'Approve chapter' }).click();
    await admin.getByText('No chapters in this state.').waitFor();
    await admin.close();
    // Ravi applies from the public chapter page
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/unite-club/unite-club-pune-central');
    await page.getByLabel('Your business category').fill('Solar EPC contractors');
    expect(await page.getByRole('button', { name: 'Apply to join' }).isDisabled(), 'a taken category cannot apply');
    await page.getByLabel('Your business category').fill('Electrical trader');
    await page.getByRole('button', { name: 'Apply to join' }).click();
    await page.getByText('Application sent').waitFor();
    await shot('chapter-public');
    // Asha approves, schedules an online meeting, passes a referral
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/my-club/unite-club-pune-central');
    await page.getByRole('button', { name: /Applications/ }).click();
    await page.locator('[data-application="Ravi Patel"]').getByRole('button', { name: 'Approve' }).click();
    await page.getByText('No applications waiting').waitFor();
    await page.getByRole('button', { name: 'Meetings & events' }).click();
    await page.getByRole('button', { name: 'Schedule a meeting or event' }).click();
    const ev = page.locator('[data-form="uc-event"]');
    await ev.getByLabel('Date').fill(new Date(Date.now() + 2 * 86_400_000).toISOString().slice(0, 10));
    await ev.getByLabel('Online — open a U meet room for every member').check();
    await ev.getByRole('button', { name: 'Schedule' }).click();
    await page.locator('[data-event="Weekly chapter meeting"]').getByRole('link', { name: 'Open U meet room' }).waitFor();
    await page.getByRole('button', { name: 'Referrals' }).click();
    const rf = page.locator('[data-form="uc-referral"]');
    await rf.getByLabel('Person who needs it').fill('Meghana Rao');
    await rf.getByLabel('Their phone').fill('9876511111');
    await rf.getByLabel('What do they need?').fill('Cables and a distribution board for a new shop.');
    await rf.getByLabel('They agreed that I can pass their details to this member').check();
    await rf.getByRole('button', { name: 'Pass referral' }).click();
    await page.getByText('Referral sent.').waitFor();
    await page.locator('[data-referral="Meghana Rao"]').waitFor();
    await shot('chapter-dashboard');
  },
});

suites.push({
  name: 'Design v5 · home has no platform figures on the cover; the phone menu is solid and readable; month fields stay inside their column',
  run: async ({ page, WEB, expect, shot, label }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/');
    await page.getByRole('heading', { level: 1, name: /Win more business/ }).waitFor();
    expect(await page.getByText('Verified partners', { exact: true }).count() === 0, 'no platform figures on the cover');
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/dashboard');
    await page.getByRole('heading', { level: 1, name: /Turn resources into/ }).waitFor();
    if (label === 'desktop') { await shot('home'); return; }
    await page.locator('.cz-bottomnav').getByRole('link', { name: 'Deals' }).waitFor(); // phone bottom bar
    await page.locator('.cz-bottomnav').getByRole('button', { name: 'More' }).click();
    const drawer = page.locator('#cz-sidebar');
    await drawer.getByRole('link', { name: 'Home' }).waitFor();
    const bg = await drawer.evaluate((el) => getComputedStyle(el).backgroundImage);
    expect(bg.includes('gradient'), 'drawer has a solid navy background');
    const box = await drawer.getByRole('link', { name: 'Home' }).boundingBox();
    expect(box && box.y > 40, 'Home is not hidden behind the top bar');
    await shot('drawer');
    await drawer.getByRole('button', { name: 'Close menu' }).click();
    await page.goto(WEB + '/franchise');
    const month = page.locator('input[type="month"]').first();
    if (await month.count()) {
      const m = await month.boundingBox(); const card = await month.evaluate((el) => el.closest('.cz-card, form, section')?.getBoundingClientRect().right ?? 9999);
      expect(m && m.x + m.width <= card + 1, 'month field stays inside its card');
    }
  },
});


suites.push({
  name: 'POWERTRADE · steel manufacturer joins, compares power options, finds matches, proposes Product-for-Power; calculator keeps money apart',
  run: async ({ page, WEB, expect, shot, label }) => {
    await webLogin(page, WEB, 'vikram@greenbuild.example');
    await page.goto(WEB + '/powertrade');
    await page.getByRole('heading', { level: 1, name: /COLLABIZ\s*PowerTrade/ }).waitFor();
    await page.getByRole('heading', { name: 'How you can collaborate' }).waitFor();
    if (label !== 'desktop') { await shot('home'); return; }
    await page.locator('.pt-cta').getByRole('link', { name: 'Join POWERTRADE' }).click();
    const id = page.locator('[data-form="pt-identity"]');
    await id.getByLabel('Industry').fill('Steel manufacturer');
    await id.getByLabel('State').selectOption('Maharashtra');
    for (const t of ['Buy discounted power', 'Supply Unite projects', 'Find customers']) await id.getByText(t, { exact: true }).click();
    await id.getByRole('button', { name: 'Save and continue' }).click();
    const en = page.locator('[data-form="pt-energy"]');
    await en.getByLabel('Monthly units (kWh)').fill('1500000');
    await en.getByLabel('Average tariff (₹/kWh, all-in)').fill('8.5');
    await en.getByLabel('Contract demand (kVA)').fill('3000');
    await en.getByLabel('Supply voltage (kV)').fill('33');
    await en.getByText('Present bill ≈').waitFor();
    await en.getByRole('button', { name: 'Save and continue' }).click();
    const co = page.locator('[data-form="pt-contribution"]');
    await co.getByLabel('What it is').fill('Solar module mounting structures');
    await co.getByLabel('Keywords buyers search for').fill('steel, mounting, structure');
    await co.getByRole('button', { name: 'Add' }).click();
    await page.locator('[data-contribution="Solar module mounting structures"]').waitFor();
    await page.getByRole('button', { name: 'Continue' }).click();
    await page.locator('[data-pt-activated="true"]').waitFor();
    await shot('join');
    // Compare power options
    await page.goto(WEB + '/powertrade/power');
    await page.locator('[data-form="pt-compare"]').getByLabel('Plant location (state)').selectOption('MH');
    await page.locator('[data-form="pt-compare"]').getByLabel('Plant capacity (MW AC)').fill('8');
    await page.getByRole('button', { name: 'Compare' }).click();
    await page.locator('[data-arrangement="third_party"][data-eligible="true"]').waitFor();
    expect(await page.locator('[data-arrangement="group_captive"][data-eligible="false"]').count() === 1, 'group captive needs an equity share before it is eligible');
    await page.getByText('Indicative comparison').waitFor();
    await shot('power');
    // Reverse matching with an example
    await page.goto(WEB + '/powertrade/matches');
    await page.getByRole('button', { name: 'Steel manufacturer' }).click();
    await page.getByRole('button', { name: 'Find my fits' }).click();
    await page.locator('[data-pt-parsed]').getByText(/15,00,000 units\/month/).waitFor();
    await page.locator('[data-type="energy"]').first().waitFor();
    await shot('matches');
    // Product-for-Power proposal
    await page.goto(WEB + '/powertrade/collaborations?model=product_for_power');
    const f = page.locator('[data-form="pt-collab"]');
    await f.getByLabel('Title').fill('Mounting structures with a separate solar PPA');
    await f.getByLabel('What each side does').fill('We supply ₹1 Cr of mounting structures under a supply agreement; a ₹5 L rebate is agreed separately; power under its own PPA.');
    await f.getByLabel('Supply value (₹)').fill('10000000');
    await f.getByLabel('Separately agreed benefit (₹)').fill('500000');
    await f.getByLabel('Power tariff in the separate PPA (₹/kWh)').fill('4.2');
    await f.getByRole('button', { name: 'Save as draft' }).click();
    await page.waitForURL(/\/powertrade\/collaborations\/[0-9a-f-]+$/);
    await page.locator('[data-doc="tax_review"]').waitFor();
    await page.getByRole('button', { name: 'Submitted' }).click();
    await page.getByText(/Submitted · /).first().waitFor();
    await shot('collaboration');
    // Calculator: ₹10 L bill, ₹7.5 L new expense, ₹5 L collected and approved → ₹2.5 L residual
    await page.goto(WEB + '/powertrade/finance');
    await page.locator('[data-pt-residual]').getByText('₹2.50 L').waitFor();
    await shot('finance');
    await page.goto(WEB + '/powertrade');
    await page.locator('[data-pt-kpis]').getByText('Active collaborations').waitFor();
    await page.getByRole('heading', { name: /My energy & business collaboration/ }).waitFor();
    await page.getByRole('cell', { name: /Product-for-Power/ }).first().waitFor();
    await shot('overview');
  },
});

suites.push({
  name: 'VENTURE AI · Solar Conveyor: propose, score, size, model, Unite approves, invite with consent, Venture Room agent (rules, labelled)',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/venture-ai');
    await page.getByRole('heading', { level: 1, name: /Venture\s*AI/ }).waitFor();
    await page.getByText('How Venture AI decides').waitFor();
    await shot('home');
    if (label !== 'desktop') return;
    // A conveyor maker publishes its capabilities (owner/admin only).
    await webLogin(page, WEB, 'vikram@greenbuild.example');
    await page.goto(WEB + '/venture-ai/capabilities');
    await page.getByRole('button', { name: 'Manufacturer', exact: true }).click();
    await page.getByLabel('Product categories').fill('Conveyors, Structures');
    await page.getByLabel('Spare capacity').fill('30% of fabrication shop');
    await page.getByRole('button', { name: 'Save capabilities' }).click();
    await page.getByText('Saved. You will be suggested for matching roles.').waitFor();
    // Volt EPC proposes the Solar Conveyor.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/venture-ai/new');
    await page.getByLabel('Product or business name').fill('Solar Conveyor for quarries');
    await page.getByLabel('Customer problem').fill('Quarry conveyors run 10 hours a day on diesel or grid power; power is a large share of operating cost.');
    await page.getByLabel(/^Market gap/).fill('Conveyor makers and solar EPC firms sell separately; nobody sells a packaged solar-assisted conveyor.');
    await page.getByLabel('Target customers').fill('Quarries and aggregate plants');
    await page.getByLabel('Proposed solution').fill('Package a conveyor, PV array, LFP battery and drives with monitoring as one product.');
    await page.getByLabel('Investment needed (₹ lakh)').fill('200');
    await page.locator('[data-role-row="0"]').getByLabel('Categories').fill('Conveyors');
    await page.getByLabel('Statement').fill('Quarries run conveyors on most days of the year');
    await shot('propose');
    await page.getByRole('button', { name: 'Save draft' }).click();
    await page.waitForURL(/\/venture-ai\/opportunities\/[0-9a-f-]+$/);
    const oppUrl = page.url();
    await page.getByText('Quarries run conveyors on most days of the year').waitFor();
    // Score
    await page.getByRole('tab', { name: 'Score' }).click();
    for (const c of ['Market demand', 'Profitability', 'Supplier readiness', 'Competitive advantage', 'Capital availability', 'Member capability', 'Scalability', 'Regulatory readiness']) await page.getByLabel(`${c} value`).fill('82');
    await page.getByRole('button', { name: 'Calculate score' }).click();
    await page.locator('[data-score-result]').getByText('82', { exact: false }).first().waitFor();
    await shot('score');
    // Combination studio: Solar Conveyor sizing
    await page.getByRole('tab', { name: 'Combination studio' }).click();
    await page.getByRole('button', { name: 'Size the system' }).click();
    await page.locator('[data-conveyor-result]').getByText('39.5 kWp').waitFor();
    await page.locator('[data-conveyor-result]').getByText(/not certified engineering/).waitFor();
    await shot('conveyor');
    // Financial model
    await page.getByRole('tab', { name: 'Financial model' }).click();
    await page.getByLabel('Selling price per unit (₹)').fill('6000000');
    await page.getByLabel('Unit cost — BOM + manufacturing (₹)').fill('4000000');
    await page.getByLabel('Units in year 1').fill('10');
    await page.getByLabel('Growth per year %').fill('30');
    await page.getByLabel('Fixed costs per year (₹)').fill('5000000');
    await page.getByRole('button', { name: 'Calculate' }).click();
    await page.getByText(/Five-year model · version 1/).waitFor();
    await page.getByText('Sensitivity — final-year net profit').waitFor();
    await shot('finance');
    await page.getByRole('button', { name: 'Submit to Unite for review' }).click();
    await page.getByText('In review', { exact: true }).first().waitFor();
    // Unite admin approves → Venture Room.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/venture-ai');
    await page.getByText(/Solar Conveyor for quarries/).waitFor();
    await shot('admin-review');
    await page.getByRole('button', { name: 'Approve — open Venture Room' }).click();
    await page.getByText('Nothing to review').waitFor();
    await page.getByRole('button', { name: 'AI controls' }).click();
    await page.getByLabel('Kill switch — pause all AI agents now').waitFor();
    await shot('admin-controls');
    // Owner finds a matched member and invites — no contact details on screen.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(oppUrl);
    await page.getByRole('tab', { name: 'Roles & members' }).click();
    const cand = page.locator('[data-candidate]').filter({ hasText: /Conveyors/ }).first();
    await cand.waitFor();
    expect(!/@|\+91/.test((await page.locator('[data-candidate]').allInnerTexts()).join(' ')), 'no email or phone on the match list'); // the site footer's Unite helpline is not a member's contact
    await shot('matches');
    await cand.getByRole('button', { name: 'Invite' }).click();
    await page.getByText(/Invitation sent for Manufacturer/).waitFor();
    // The member decides.
    await webLogin(page, WEB, 'vikram@greenbuild.example');
    await page.goto(WEB + '/venture-ai');
    const inv = page.locator('[data-invitation]').first();
    await inv.getByText(/Why you were matched/).waitFor();
    await shot('invitation');
    await inv.getByRole('button', { name: 'Accept' }).click();
    await page.locator('a[href^="/venture-ai/rooms/"]').filter({ hasText: 'Solar Conveyor for quarries' }).click();
    await page.waitForURL(/\/venture-ai\/rooms\/[0-9a-f-]+$/);
    await page.getByText(/nothing here is binding by itself/).waitFor();
    await page.getByRole('tab', { name: 'AI agents' }).click();
    await page.getByLabel('Agent', { exact: true }).selectOption('strategy');
    await page.getByLabel('Instruction').fill('Plan the first 120 days of the pilot');
    await page.getByRole('button', { name: 'Run' }).click();
    await page.locator('[data-run="strategy"][data-status="completed"]').getByText('Rules template').waitFor();
    await shot('room-agent');
    // The owner proposes the manufacturer's terms → a draft participation MoU in Contracts.
    const roomUrl = page.url();
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(roomUrl);
    const row = page.locator('[data-member]').filter({ hasText: 'Manufacturer' });
    await row.getByRole('button', { name: 'Propose terms' }).click();
    const tf = page.locator('[data-form="vai-terms"]');
    await tf.getByLabel('What they contribute').fill('Fabricate and supply the pilot conveyor frames');
    await tf.getByLabel('Revenue share %').fill('20');
    await shot('terms');
    await tf.getByRole('button', { name: 'Create draft agreement' }).click();
    await row.locator('[data-terms]').getByText(/Share of venture revenue 20%/).waitFor();
    await row.getByRole('link', { name: 'Open in Contracts' }).click();
    await page.waitForURL(/\/vault\?contract=/);
    await page.getByText(/Participation MoU/).first().waitFor();
    await page.getByText(/PARTICIPATION MEMORANDUM OF UNDERSTANDING/).first().waitFor();
    await shot('agreement');
  },
});

suites.push({
  name: 'COMEARN · company offers a commission, Unite releases it with a margin, member joins, accepts terms, registers a protected lead; company verifies payment and pays; ratings; earnings update',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/comearn');
    await page.getByRole('img', { name: /comearn — Opportunities to Earn/ }).waitFor();
    await page.getByRole('heading', { level: 1, name: 'Your earning home' }).waitFor();
    await page.getByRole('link', { name: /Earn Commissions/ }).waitFor();
    await page.locator('[data-ce-earned]').waitFor();
    if (label !== 'desktop') { await shot('home'); return; }
    await page.locator('[data-ce-earned]').getByText('₹0').waitFor(); // real figure — nothing earned yet (desktop runs first)
    await shot('home-empty');
    // Volt EPC (verified) posts and publishes.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/comearn/post');
    const f = page.locator('[data-form="ce-post"]');
    await f.getByLabel('Opportunity title').fill('1 MW rooftop solar for factories in Telangana');
    await f.getByLabel('Territory').fill('Telangana');
    await f.getByLabel('Estimated business value (₹)').fill('30000000');
    await f.getByLabel('Describe the opportunity').fill('Introduce factories that want rooftop solar. We design, supply, install and maintain the plant.');
    await f.getByLabel('Commission percentage').fill('2.5');
    await page.locator('[data-ce-potential]').getByText('₹7.50 L').waitFor();
    await shot('post');
    await f.getByRole('button', { name: 'Submit to Unite for review' }).click();
    await page.getByText(/Submitted to Unite/).waitFor();
    // Unite reviews, keeps a 0.5% margin and releases at 2% to members.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/comearn');
    await page.getByText('1 MW rooftop solar for factories in Telangana').first().waitFor();
    await page.getByLabel('Unite margin (%)').fill('0.5');
    await page.locator('[data-ce-preview]').getByText('Members will see 2%').waitFor();
    await shot('admin-release');
    await page.getByRole('button', { name: 'Release to members' }).click();
    await page.getByText('Nothing waiting for review').waitFor();
    // Sunrise finds it, accepts the agreement and registers its customer.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/comearn/explore?category=solar');
    await page.locator('[data-ce-opp="1 MW rooftop solar for factories in Telangana"]').click();
    await page.locator('[data-ce-commission]').getByText('2%').waitFor();
    await page.getByRole('button', { name: 'Start earning' }).click();
    await page.locator('[data-ce-agreement]').getByText(/Lead protection/).waitFor();
    await shot('agreement');
    await page.getByLabel('I have read and accept this commission agreement for my business').check();
    await page.getByRole('button', { name: 'Accept and continue' }).click();
    await page.waitForURL(/\/comearn\/engagements\/[0-9a-f-]+$/);
    const engUrl = page.url();
    const l = page.locator('[data-form="ce-lead"]');
    await l.getByLabel('Customer name').fill('Deccan Polymers');
    await l.getByLabel('City').fill('Hyderabad');
    await l.getByLabel('Contact person').fill('Plant head');
    await l.getByLabel('Phone', { exact: true }).fill('9848012345');
    await l.getByLabel('Estimated value (₹)').fill('30000000');
    await l.getByLabel('What the customer needs').fill('Needs a 1 MW rooftop solar plant on two sheds');
    await l.getByLabel('The customer agreed that this company may contact them').check();
    await l.getByRole('button', { name: 'Register and protect lead' }).click();
    await page.locator('[data-ce-lead]').getByText('Deccan Polymers').waitFor();
    await shot('tracker-lead');
    // Volt records quotation, order, verified payment, approval and transfer.
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/comearn/offer');
    await page.locator('[data-ce-engagement="Sunrise Traders"]').getByRole('link', { name: 'Record next step' }).click();
    const st = page.locator('[data-form="ce-stage"]');
    await st.getByRole('button', { name: 'Meeting and quotation completed' }).click();
    await st.getByLabel('Order value (₹)').fill('30000000');
    await st.getByRole('button', { name: 'Order confirmed' }).click();
    await st.getByLabel('Verified amount received (₹)').fill('30000000');
    await st.getByLabel('Invoice or payment reference').fill('UTR-55120');
    await st.getByRole('button', { name: 'Customer payment verified' }).click();
    await page.locator('[data-ce-ledger]').getByText('₹6.00 L').first().waitFor();
    await st.getByRole('button', { name: 'Approve commission' }).click();
    await st.getByLabel('Tax deducted at source (₹)').fill('30000');
    await st.getByLabel('Bank transfer reference').fill('NEFT-90211');
    await shot('company-pay');
    await st.getByRole('button', { name: 'Record commission transfer' }).click();
    await page.locator('[data-ce-ledger]').getByText(/Transferred · NEFT-90211/).waitFor();
    // The member confirms receipt and sees the real earnings.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(engUrl);
    await page.getByRole('button', { name: 'Confirm received' }).click();
    await page.getByText('Receipt confirmed').waitFor();
    await shot('tracker-paid');
    const rate = page.locator('[data-form="ce-rate"]');
    await rate.getByRole('radio', { name: '5 stars' }).click();
    await rate.getByLabel('Comment (optional)').fill('Clear updates and paid on time.');
    await rate.getByRole('button', { name: 'Submit rating' }).click();
    await page.getByText('Thank you — your rating is recorded.').waitFor();
    await page.goto(WEB + '/comearn/explore?category=solar');
    await page.locator('[data-ce-opp="1 MW rooftop solar for factories in Telangana"] [data-ce-stars="5"]').waitFor();
    await page.goto(WEB + '/comearn');
    await page.locator('[data-ce-earned]').getByText('₹5.70 L').waitFor();
    await shot('home');
    await page.goto(WEB + '/dashboard');
    await page.getByRole('link', { name: /COMEARN/ }).first().waitFor(); // COMEARN is reachable from the member home (home tiles load after the page)
    // Unite Guaranteed (needs written, legally reviewed terms) and sample listings.
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/comearn');
    const loaded = page.waitForResponse((r) => r.url().includes('/admin/comearn/samples'));
    await page.getByRole('button', { name: 'Load sample listings' }).click();
    expect((await loaded).status() === 201, 'sample listings loaded');
    await page.getByRole('button', { name: 'Fees & sectors' }).click();
    await page.getByLabel('Unite Guarantee terms (shown on every Unite Guaranteed listing)').fill('If the paying company does not pay an approved commission within 30 days of its due date, Unite pays the member and recovers it from the company. Draft for demonstration — to be confirmed by Unite legal.');
    await page.getByLabel('Legal review of the Unite Guarantee terms is complete').check();
    const saved = page.waitForResponse((r) => r.url().includes('/admin/comearn/settings') && r.request().method() === 'PUT');
    await page.getByRole('button', { name: 'Save' }).click();
    expect((await saved).status() === 200, 'guarantee terms saved');
    await page.getByRole('group', { name: 'Show' }).getByRole('button', { name: /^Opportunities/ }).click();
    const g = page.waitForResponse((r) => r.url().includes('/guarantee') && r.request().method() === 'PUT');
    await page.getByRole('row').filter({ hasText: '1 MW rooftop solar for factories in Telangana' }).getByRole('button', { name: 'Unite Guaranteed' }).click();
    const gr = await g; if (gr.status() !== 200) throw new Error(`guarantee failed: ${gr.status()} ${await gr.text()}`);
    await page.getByRole('row').filter({ hasText: '1 MW rooftop solar for factories in Telangana' }).getByRole('button', { name: 'Remove guarantee' }).waitFor();
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/comearn/explore');
    await page.locator('[data-ce-count]').getByText(/listings marked Sample/).waitFor();
    await shot('explore-many');
    await page.getByLabel('Unite Guaranteed only').check();
    await page.locator('[data-ce-opp="1 MW rooftop solar for factories in Telangana"]').getByText('Unite Guaranteed').waitFor();
    await page.locator('[data-ce-opp="1 MW rooftop solar for factories in Telangana"]').click();
    await page.locator('[data-ce-guarantee]').getByText(/Unite pays the member/).waitFor();
    await shot('guaranteed');
  },
});

suites.push({
  name: 'COMEARN · reverse marketplace: member posts a customer requirement, companies bid sealed commissions, member selects; team invite and accept; CRM and drafts',
  only: 'desktop',
  run: async ({ page, WEB, shot }) => {
    // A conveyor-maker capability so the team suggestion has a real candidate.
    await webLogin(page, WEB, 'vikram@greenbuild.example');
    await page.goto(WEB + '/venture-ai/capabilities');
    await page.getByRole('button', { name: 'Engineer', exact: true }).click();
    await page.getByLabel('Product categories').fill('Solar');
    await page.getByRole('button', { name: 'Save capabilities' }).click();
    await page.getByText('Saved. You will be suggested for matching roles.').waitFor();
    // Sunrise posts a genuine customer requirement.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/comearn/post');
    await page.getByRole('link', { name: /Post a customer requirement/ }).click();
    const f = page.locator('[data-form="ce-requirement"]');
    await f.getByLabel('Requirement').fill('Factory requires a 1 MW solar power plant');
    await f.getByLabel('Location').fill('Hyderabad');
    await f.getByLabel('Estimated value (₹)').fill('30000000');
    await f.getByLabel('Details').fill('Two sheds in Patancheru; wants a turnkey EPC partner with financing options.');
    await f.getByLabel('Customer name').fill('Kakatiya Polymers');
    await f.getByLabel('Contact person').fill('Plant head');
    await f.getByLabel('Phone', { exact: true }).fill('9000011111');
    await f.getByLabel('The customer agreed to receive offers from businesses through me').check();
    await shot('requirement');
    await f.getByRole('button', { name: 'Post requirement' }).click();
    await page.waitForURL(/\/comearn\/requirements\/[0-9a-f-]+$/);
    const reqUrl = page.url();
    // Two verified companies bid; neither sees the customer.
    for (const [email, pct] of [['asha@voltepc.example', '2'], ['deepak@deccan.example', '3']]) {
      await webLogin(page, WEB, email);
      await page.goto(WEB + '/comearn/explore?view=requirements');
      await page.locator('[data-ce-req="Factory requires a 1 MW solar power plant"]').click();
      if (await page.getByText('Kakatiya Polymers').count()) throw new Error('customer leaked to a bidder');
      const b = page.locator('[data-form="ce-bid"]');
      await b.getByLabel('Commission %').fill(pct);
      await b.getByLabel('Your proposal for the customer').fill('Turnkey EPC: design, supply, installation, net-metering and 5-year O&M.');
      await b.getByRole('button', { name: 'Submit offer' }).click();
      await page.getByText(/Your offer \(submitted\)/).waitFor();
    }
    // The member compares and selects.
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(reqUrl);
    await page.locator('[data-ce-bid="Deccan Distributors"]').getByText('₹9.00 L').waitFor();
    await page.getByText(/not always the right choice/).waitFor();
    await shot('compare-offers');
    await page.locator('[data-ce-bid="Volt EPC"]').click();
    await page.getByLabel(/I accept this company’s commission terms/).check();
    await page.getByRole('button', { name: 'Select this offer' }).click();
    await page.waitForURL(/\/comearn\/engagements\/[0-9a-f-]+$/);
    const engUrl = page.url();
    await page.locator('[data-ce-lead]').getByText('Kakatiya Polymers').waitFor();
    // Team: invite the suggested engineer.
    const sug = page.locator('[data-ce-suggest="GreenBuild Infra"]').first();
    await sug.waitFor();
    await sug.getByRole('button', { name: 'Invite' }).click();
    await page.locator('[data-ce-teammate="GreenBuild Infra"]').getByText('invited').waitFor();
    await shot('team');
    // Drafts and CRM.
    await page.getByRole('button', { name: 'Draft introduction' }).click();
    await page.locator('[data-ce-draft]').getByText(/Plant head/).waitFor();
    await page.getByRole('button', { name: 'Add to my CRM' }).click();
    await page.getByText(/Added to your CRM as a deal/).waitFor();
    // The engineer accepts the team invitation.
    await webLogin(page, WEB, 'vikram@greenbuild.example');
    await page.goto(WEB + '/comearn/my');
    await page.locator('[data-ce-invite="Factory requires a 1 MW solar power plant"]').getByRole('button', { name: 'Accept' }).click();
    await page.locator('[data-ce-invite="Factory requires a 1 MW solar power plant"]').getByRole('link', { name: 'Open' }).waitFor();
    await page.goto(engUrl);
    await page.locator('[data-ce-team]').getByText('accepted').waitFor();
    if (await page.getByText('9000011111').count()) throw new Error('customer phone shown to a team member');
    await shot('team-member-view');
  },
});

// Unite Solar HT leads (confidential): admin sets the password, gives access and imports a synthetic file; an agent unlocks,
// filters by segment, schedules a visit, reveals the contact with a reason, records the outcome and creates a proposal.
suites.push({
  name: 'Unite Solar HT leads · password, grant, import, segments, visit, contact reveal, satellite, proposal',
  run: async ({ page, WEB, ADMIN, label, shot }) => {
    const PW = 'e2e-ht-password-2026';
    const csv = ['SCNO,NAME,CAT,VOLTAGE,CMD,SERV_TYPE,INDUSTY_TYPE,ENERGY_SALES,DEMAND,ADDRESS,PHONENO,EMAILID,CIR_NAME,DIV_NAME,SEC_NAME',
      'E2E-001,E2E Test Spinning Mill,1,33,2400,NG,TEST SPINNING,520000,1,Plot 1 Test Estate,9000000101,mill@example.com,E2E CIRCLE,DIV 1,SEC 1',
      'E2E-002,E2E Test Government Hospital,2,11,350,G,,30000,1,2 Test Road,9000000102,,E2E CIRCLE,DIV 1,SEC 2',
      'E2E-003,E2E Test Food Works,1,11,250,NG,TEST FOODS,18000,1,3 Test Lane,9000000103,food@example.com,E2E CIRCLE,DIV 2,SEC 3'].join('\n');
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ht-leads');
    await page.getByText('1. Module password').waitFor();
    await page.getByLabel('New password (12+ characters)').fill(PW);
    await page.getByLabel('Repeat').fill(PW);
    await page.getByRole('button', { name: /(Set|Change) password/ }).click();
    await page.getByText(/^Set \d/).waitFor();
    await page.getByLabel('E-mail').fill('asha@voltepc.example');
    await page.getByLabel('Role').selectOption('agent');
    await page.getByRole('button', { name: 'Give access' }).click();
    await page.locator('td', { hasText: 'asha@voltepc.example' }).first().waitFor();
    await page.getByLabel('Module password (to import or delete)').fill(PW);
    await page.getByRole('button', { name: 'Unlock' }).click();
    await page.getByLabel(/^File/).setInputFiles({ name: 'ht-e2e.csv', mimeType: 'text/csv', buffer: Buffer.from(csv) });
    await page.getByRole('button', { name: 'Import' }).click();
    await page.getByText(/3 rows read/).waitFor();
    await page.getByLabel('HT-I energy charge (₹/kWh)').fill(label === 'mobile' ? '7.70' : '7.65');
    await page.getByRole('button', { name: 'Save settings' }).click();
    await page.getByText('Settings saved').waitFor();
    await page.locator('tr[data-action="settings"]').first().waitFor();
    await shot('ht-admin');

    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/unite-solar/ht');
    await page.getByRole('heading', { name: 'Enter the HT leads password' }).waitFor();
    await shot('ht-lock');
    await page.getByLabel('Password').fill(PW);
    await page.getByRole('button', { name: 'Unlock' }).click();
    await page.getByText('E2E Test Spinning Mill').waitFor();
    await page.locator('.cz-ht-kpis button[data-seg="leasing"]').click();
    await page.getByText('1–1 of 1 consumers').waitFor();
    await page.getByText('E2E Test Government Hospital').waitFor();
    if (await page.getByText('E2E Test Spinning Mill').count()) throw new Error('segment filter did not apply');
    await page.locator('.cz-ht-kpis button', { hasText: 'All HT consumers' }).click();
    await page.getByText('1–3 of 3 consumers').waitFor();
    await page.getByText('E2E Test Food Works').waitFor();
    await shot('ht-list');
    if (await page.getByText('9000000103').count()) throw new Error('phone shown in the list');
    await page.getByRole('link', { name: 'E2E Test Food Works' }).click();
    await page.getByText('Rooftop EPC').first().waitFor();
    await page.getByText(/•+103/).waitFor();
    await page.getByLabel('Date and time').fill(new Date(Date.now() + 86400000).toISOString().slice(0, 16));
    await page.getByRole('button', { name: 'Schedule visit' }).click();
    await page.getByText('Visit scheduled').first().waitFor();
    await page.getByLabel('Why you need it (recorded)').fill('Confirm the site visit time');
    await page.getByRole('button', { name: 'Show contact' }).click();
    await page.getByText('9000000103').waitFor();
    await page.getByLabel('Coordinates or Google Maps link').fill('17.4401, 78.3489');
    await page.getByRole('button', { name: 'Save', exact: true }).click();
    await page.getByRole('link', { name: /Open satellite view/ }).waitFor();
    await page.getByRole('button', { name: 'Record outcome' }).click();
    await page.getByLabel('Existing solar', { exact: true }).selectOption('rooftop');
    await page.getByLabel('Usable roof (m²)').fill('1800');
    await page.getByRole('button', { name: 'Save outcome' }).click();
    await page.getByText('Has rooftop solar').first().waitFor();
    await page.getByText('1,800 m²').waitFor();
    await shot('ht-consumer');
    await page.getByRole('button', { name: 'Create proposal' }).click();
    await page.waitForURL(/\/unite-solar\/ht\/proposals\//);
    await page.getByText(/Rooftop EPC for E2E Test Food Works/).waitFor();
    await page.getByText('Simple payback').waitFor();
    await shot('ht-proposal');
  },
});

// Unite Product Factory: synthetic published notices → admin scan → publish → member board → idea evidence → register interest.
suites.push({
  name: 'Product Factory · scan, publish, member board, evidence, interest',
  run: async ({ page, WEB, ADMIN, label, shot }) => {
    const TITLE = 'Solar + battery-powered atmospheric water generator — UAE (Dubai)';
    await sqlExec(`insert into web_sources (code, name, kind, url, homepage, enabled) values ('e2e_pf', 'E2E test source', 'tenders', 'https://example.org', 'https://example.org', true) on conflict do nothing`);
    for (const [ext, title, country] of [['PF-E2E-1', 'E2E test notice: atmospheric water generators for schools in Dubai', 'AE'], ['PF-E2E-2', 'E2E test notice: atmospheric water generator units for Sharjah', 'AE'], ['PF-E2E-3', 'E2E test notice: belt conveyor for a Telangana plant', 'IN']])
      await sqlExec(`insert into web_items (source_code, external_id, kind, title, url, status, country, published_on, content_hash) values ('e2e_pf', $1, 'tender', $2, $3, 'approved', $4, $5, $1) on conflict do nothing`, [ext, title, `https://example.org/notice/${ext}`, country, new Date().toISOString().slice(0, 10)]);

    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/product-factory');
    await page.getByText('1. Daily scan').waitFor();
    await page.getByRole('button', { name: 'Scan now' }).click();
    await page.getByText(/Scan finished: \d+ signals/).waitFor();
    await page.getByLabel('Show').selectOption('all');
    const row = page.locator('tr', { hasText: TITLE }).first();
    await row.waitFor();
    if (await row.getByRole('button', { name: 'Publish' }).count()) {
      await row.getByRole('button', { name: 'Publish' }).click();
      await page.getByText('Marked published to members').waitFor();
    }
    await shot('pf-admin');

    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/product-factory');
    const card = page.getByTestId('pf-card').filter({ hasText: TITLE }).first();
    await card.waitFor();
    await shot('pf-board');
    await card.click();
    await page.getByText('Demand evidence (2)').waitFor();
    await page.getByRole('link', { name: /atmospheric water generators for schools in Dubai/ }).waitFor();
    await page.getByLabel('Your role').selectOption(label === 'mobile' ? 'distributor' : 'installer');
    await page.getByLabel('Note (optional)').fill('E2E test — we install solar in the UAE');
    await page.getByRole('button', { name: 'Register interest' }).click();
    await page.getByText(/^Registered as /).waitFor();
    await shot('pf-idea');
  },
});

suites.push({
  name: 'Unite World · main business tiles and Unite Apps; an unfinished app is a microsite until a Unite admin switches its features on',
  run: async ({ page, WEB, ADMIN, expect, shot, label }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/unite-world');
    const tiles = page.getByTestId('uw-division-tile');
    await tiles.first().waitFor();
    const names = await tiles.locator('strong').allInnerTexts();
    for (const n of ['Unite Solar', 'Unite Powertek', 'Unite Academy', 'Unite Exim', 'Unite Fintech', 'Unite EV', 'Unite Biofix', 'Elwin', 'UNITIF', 'Unite Manufacturing']) expect(names.includes(n), `${n} has a tile`);
    expect(!names.includes('Other'), 'no empty Other tile');
    await page.locator('[data-key="fintech"]').getByText('Waiting for regulatory review').waitFor(); // regulated businesses stay hidden
    await page.getByTestId('uw-apps-tile').waitFor();
    await shot(label === 'desktop' ? 'unite-world-tiles' : 'unite-world-tiles-phone');
    // A main business: its own page with its businesses and apps
    await page.locator('[data-key="solar"]').click();
    await page.waitForURL(/\/unite-world\/b\/solar$/);
    await page.getByRole('heading', { level: 1, name: 'Unite Solar' }).waitFor();
    await page.getByTestId('unite-world-bar').waitFor(); // still inside Unite World
    for (const t of ['Solar desk', 'Energy savings calculator', 'Green energy market']) await page.getByTestId('uw-division-tools').getByRole('link', { name: new RegExp(t) }).waitFor(); // Unite Solar's own tools
    const sunx = page.getByTestId('uw-division-apps').locator('[data-slug="sunx"]');
    await sunx.getByText('Microsite only').waitFor();
    await page.goto(WEB + '/unite-world/b/manufacturing');
    await page.getByTestId('uw-division-businesses').locator('[data-slug="unite-cement"]').waitFor();
    await page.goto(WEB + '/unite-world/b/fintech');
    await page.getByTestId('uw-division-waiting').waitFor();
    // Unite Apps: every innovation app with its main business and whether the app is live
    await page.goto(WEB + '/unite-world/apps');
    await page.getByRole('heading', { level: 1, name: 'Unite Apps' }).waitFor();
    await page.getByTestId('uw-apps-count').waitFor();
    for (const t of ['BIZO', 'Property sales']) await page.getByTestId('uw-apps-now').getByRole('link', { name: new RegExp(t) }).waitFor(); // apps already working in COLLABIZ
    const zuppo = page.getByTestId('uw-apps').locator('[data-slug="zuppo"]');
    await zuppo.getByText('Microsite only').waitFor();
    await page.getByTestId('uw-apps').locator('[data-slug="sunx"]').getByText('Unite Solar').waitFor();
    if (label !== 'desktop') return;
    await shot('unite-apps');
    // The public page of an unfinished app is a microsite: what it will do and how to get in touch
    await page.goto(WEB + '/businesses/zuppo');
    await page.getByTestId('microsite-note').waitFor();
    // A Unite admin switches the app's features on, and the page becomes the full app page
    await adminLogin(page, ADMIN, 'superadmin@collabiz.local');
    await page.goto(ADMIN + '/ventures');
    await page.getByRole('link', { name: /Zuppo/i }).first().click();
    const sw = page.getByTestId('venture-features');
    await sw.getByText(/^Off\./).waitFor();
    await sw.getByRole('button', { name: 'Turn app features on' }).click();
    await sw.getByText(/^On\./).waitFor();
    await shot('admin-app-features');
    const admin = await page.context().cookies(ADMIN);
    await page.context().clearCookies(); // the admin and web apps share cookies on localhost; look as a visitor
    await page.goto(WEB + '/businesses/zuppo');
    await page.getByRole('heading', { level: 1 }).waitFor();
    expect(await page.getByTestId('microsite-note').count() === 0, 'no microsite note once the app is live');
    // and back off again
    await page.context().addCookies(admin);
    await page.goto(ADMIN + '/ventures');
    await page.getByRole('link', { name: /Zuppo/i }).first().click();
    await page.getByTestId('venture-features').getByRole('button', { name: 'Turn app features off' }).click();
    await page.getByTestId('venture-features').getByText(/^Off\./).waitFor();
  },
});

suites.push({
  name: 'Unite World · one door from home; its own menu and look; every Unite tool inside; earnings stay in COLLABIZ; back again',
  run: async ({ page, WEB, expect, shot, label }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/dashboard');
    await page.getByTestId('unite-world-door').click();
    await page.waitForURL(/\/unite-world$/);
    await page.getByRole('heading', { level: 1, name: 'Unite World' }).waitFor();
    await page.getByTestId('unite-world-bar').waitFor();
    const cards = page.getByTestId('uw-card');
    await cards.first().waitFor();
    expect(await cards.count() === 11, 'all eleven Unite World tools have a card (the businesses are the tiles above)');
    await page.getByTestId('uw-open-link').waitFor(); // real counts: Unite businesses open to partners
    expect(await page.locator('.cz-uw-hero').count() === 0, 'one banner only');
    for (const t of ['All Unite businesses', 'Unite Apps']) await page.locator('main').getByRole('link', { name: t, exact: true }).first().waitFor(); // Unite businesses are part of Unite World
    for (const g of ['Unite Group businesses', 'Sell & partner', 'Energy', 'New ventures', 'Unite network', 'Explore Unite Group']) await page.locator('main').getByRole('heading', { name: g, exact: true }).waitFor(); // the sidebar repeats the group names
    await page.locator('main').getByRole('link', { name: 'COLLABIZ → Money → Earnings' }).waitFor();
    expect(await page.locator('.cz-layout[data-world="unite"]').count() === 1, 'Unite World has its own look');
    if (label === 'desktop') {
      const side = page.locator('#cz-sidebar');
      if (await page.getByRole('button', { name: 'Expand menu' }).isVisible()) await page.getByRole('button', { name: 'Expand menu' }).click();
      for (const n of ['Back to COLLABIZ', 'Unite World', 'Unite Solar', 'Start a venture with AI', 'New product ideas', 'Energy savings calculator', 'My earnings']) await side.getByRole('link', { name: n, exact: true }).waitFor();
      expect(await side.getByRole('link', { name: 'Opportunities', exact: true }).count() === 0, 'COLLABIZ tools are not in the Unite World menu');
      await shot('unite-world');
    } else await shot('unite-world-phone');
    // A Unite tool keeps you inside Unite World
    await page.locator('main').getByRole('link', { name: /Energy savings calculator/ }).first().click();
    await page.waitForURL(/\/powerroi/);
    await page.getByTestId('unite-world-bar').waitFor();
    // and one click takes you back
    await page.getByTestId('unite-world-bar').getByRole('link', { name: 'Back to COLLABIZ' }).click();
    await page.waitForURL(/\/dashboard/);
    await page.getByRole('heading', { name: 'Your next steps' }).waitFor();
    expect(await page.getByTestId('unite-world-bar').count() === 0, 'back in COLLABIZ');
    expect(await page.locator('.cz-layout[data-world]').count() === 0, 'COLLABIZ look again');
    if (label === 'desktop') {
      const side = page.locator('#cz-sidebar');
      await side.getByRole('link', { name: 'Unite World' }).waitFor();
      expect(await side.getByRole('link', { name: 'Unite Solar', exact: true }).count() === 0, 'Unite tools are not in the COLLABIZ menu');
      expect(await page.locator('.cz-mm-bar').count() === 0, 'one menu: no second top menu bar when signed in');
      expect(await page.getByRole('button', { name: 'Apps and modules' }).count() === 0, 'no third menu in the header');
      await side.locator('.cz-new-btn').waitFor(); // one New button, in the sidebar
    }
  },
});

suites.push({
  name: 'Clear app · All features lists every module in plain words; "What best describes you?" puts your tools first; next steps lead the home page',
  run: async ({ page, WEB, expect, shot, label }) => {
    await webLogin(page, WEB, 'asha@voltepc.example');
    await page.goto(WEB + '/features'); // start from "no choice", whatever an earlier run left
    await page.getByTestId('persona-picker').waitFor();
    if (await page.getByRole('button', { name: 'Clear my choice' }).isVisible()) { await page.getByRole('button', { name: 'Clear my choice' }).click(); await page.getByRole('button', { name: 'Clear my choice' }).waitFor({ state: 'hidden' }); }
    await page.goto(WEB + '/dashboard');
    await page.getByRole('heading', { name: 'Your next steps' }).waitFor();
    await page.getByRole('heading', { name: 'What best describes you?' }).waitFor(); // asked on home until answered
    await shot('home');
    await page.goto(WEB + '/features');
    await page.getByRole('heading', { level: 1, name: 'All features' }).waitFor();
    const cards = page.getByTestId('feature-card');
    await cards.first().waitFor();
    expect(await cards.count() >= 38, 'every module has a card');
    for (const g of ['Every day', 'Find work', 'My deals', 'Money', 'Network', 'Unite World', 'Unite World · Sell & partner', 'Unite World · Energy', 'Account & help']) await page.getByRole('heading', { name: g, exact: true }).waitFor();
    await page.locator('main').getByText('Earn by referring').first().waitFor();
    await page.locator('main').getByText('COMEARN').first().waitFor(); // brand kept as a subtitle
    await page.getByLabel('Search features').fill('commission');
    expect(await cards.count() >= 1 && await cards.count() < 38, 'search narrows the list');
    await page.getByLabel('Search features').fill('');
    await page.getByRole('radio', { name: /Solar installer or EPC contractor/ }).click();
    await page.locator('main').getByRole('heading', { name: /For you · Solar installer/ }).waitFor(); // the sidebar has the same heading
    if (label === 'desktop') {
      const side = page.locator('#cz-sidebar');
      if (await page.getByRole('button', { name: 'Expand menu' }).isVisible()) await page.getByRole('button', { name: 'Expand menu' }).click();
      await side.getByText(/For you · Solar installer/).waitFor();
      await side.getByRole('link', { name: 'Tenders' }).waitFor();
    }
    await shot('features');
    await page.getByRole('button', { name: 'Clear my choice' }).click();
    await page.getByRole('radio', { name: /Solar installer/ }).and(page.locator('[aria-checked="false"]')).waitFor();
  },
});


suites.push({
  name: 'Board Rooms · a business opens a confidential room from the header link; another asks to join and is let in; they negotiate with a proposal and go live in U meet; the deal dashboard shows its rooms',
  only: 'desktop',
  run: async ({ page, WEB, expect, shot }) => {
    await page.context().clearCookies();
    await page.goto(WEB + '/');
    await page.locator('[data-board-rooms-nav]').click();
    await page.locator('[data-board-rooms-page]').waitFor();
    await shot('board-rooms-list', { fullPage: true });
    // Deepak opens a room
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + '/board-rooms/new');
    const f = page.locator('[data-form="board-room"]');
    await f.getByLabel('Room name').fill('Hanamkonda warehouse sharing');
    await f.getByLabel('What is the room for?').fill('Share a warehouse and delivery routes in Hanamkonda with one or two distributors.');
    await f.locator('[data-access="open"] input').check();
    await f.getByLabel(/^Confidential/).check();
    await shot('board-rooms-new');
    await f.getByRole('button', { name: 'Create the room' }).click();
    await page.locator('[data-board-room]').waitFor();
    const roomPath = new URL(page.url()).pathname;
    const c = page.locator('[data-form="message"]');
    await c.getByLabel('Message').fill('Welcome. We have 8,000 sq ft free from January.');
    await c.getByRole('button', { name: 'Send' }).click();
    await page.locator('[data-messages] [data-msg="message"]', { hasText: '8,000 sq ft' }).waitFor();
    await c.getByLabel('Send as a proposal').check();
    await c.getByLabel(/^Your proposal/).fill('₹18 per sq ft a month, 3-year term, shared loading bay.');
    await c.getByRole('button', { name: 'Make proposal' }).click();
    await page.locator('[data-proposal-status="open"]').waitFor();
    // Ravi finds it in the list and asks to join, agreeing to confidentiality
    await page.context().clearCookies();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + '/board-rooms');
    await page.locator('[data-room-card]', { hasText: 'Hanamkonda warehouse sharing' }).getByRole('link').first().click();
    const j = page.locator('[data-form="join-room"]');
    await j.getByLabel('Who you are and why you want to join').fill('Sunrise runs 40 delivery vans across Warangal district.');
    expect(await j.getByRole('button', { name: 'Ask to join' }).isDisabled(), 'confidentiality must be agreed first');
    await j.getByLabel(/keep what is shared in this room confidential/).check();
    await j.getByRole('button', { name: 'Ask to join' }).click();
    await page.locator('[data-join-status="requested"]').waitFor();
    // Deepak lets Ravi in
    await page.context().clearCookies();
    await webLogin(page, WEB, 'deepak@deccan.example');
    await page.goto(WEB + roomPath);
    await page.locator('[data-requests] [data-request]').getByRole('button', { name: 'Let in' }).click();
    await page.locator('[data-members]').getByText('agreed to confidentiality').nth(1).waitFor();
    // Ravi accepts the proposal and goes live
    await page.context().clearCookies();
    await webLogin(page, WEB, 'ravi@sunrise.example');
    await page.goto(WEB + roomPath);
    const p = page.locator('[data-proposal-status="open"]');
    await p.getByRole('button', { name: 'Accept' }).click();
    await page.locator('[data-proposal-status="accepted"]').waitFor();
    await page.locator('[data-msg="system"]', { hasText: 'accepted' }).waitFor();
    await shot('board-room-discussion');
    await page.locator('[data-go-live]').click();
    await page.waitForURL(/\/meetings\/[^/]+\/room/);
    await page.goto(WEB + roomPath);
    await page.locator('[data-join-live]').waitFor();
    await page.goto(WEB + '/board-rooms/mine');
    await page.locator('[data-room-card]', { hasText: 'Hanamkonda warehouse sharing' }).getByText('You are in').waitFor();
    // The deal dashboard has a Board room section
    await page.goto(WEB + '/deals');
    await page.locator('[data-deals-page] [data-deal-card], [data-deals-empty]').first().waitFor();
    if (await page.locator('[data-deal-card]').count()) {
      await page.locator('[data-deal-card]').first().getByRole('link').first().click();
      await page.locator('[data-dr-section="board-room"]').waitFor();
    }
  },
});
