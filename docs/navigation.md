# How the site is organised (24 Nov 2026)

COLLABIZ is organised around **the four reasons people come**. Each has one clear door.

| Path | For | Goes to |
|---|---|---|
| **Buy from Unite** | Homes, shops, factories, builders | `/businesses`: solar quotes, Unite products, property, courses |
| **Sell Unite products** | Dealers, distributors, stores, franchises | `/partner-with-unite`: matching agent and application |
| **Grow my business** | Any industry, anywhere | `/join`: Unite Industry Club, with the member's own board |
| **Earn as a partner** | Consultants, agents, EPC companies | `/signup`: protected leads, tenders, teams, commissions |

## Public site
- **Header:** five links (Unite businesses, Sell Unite products, Industry Club, Opportunities, How it works), plus Sign in and one **Get started** button that opens `/start`. Previously there were 11 links and three different "join" buttons.
- **`/start`:** the four paths, explained in plain words.
- **Home page:**
  - hero (Get started · Explore Unite businesses)
  - **the four paths**
  - Unite businesses
  - Sell Unite brand products
  - how it works, with a featured opportunity
  - trust
  - "Not sure where to start?"

  The feature list, the four routes for business and the industry lists moved to **How it works** and the footer, so nothing was lost.
- **Footer:** Get started (the four paths) · Explore · Company · Support, including the Terms and legal documents.

## Signed-in members (clear app, 6 Dec 2026)
COLLABIZ in one sentence: **find partners, protect your leads and get paid.** The menu follows that.

**Two worlds (6 Dec 2026, later the same day).** COLLABIZ is the open business network for any business. **Unite World**
is a separate space for working with Unite Group, with its own menu and look (green). Money always stays in COLLABIZ.

- **COLLABIZ menu, top:** Home, My tasks, Messages & meetings, **Unite World** (highlighted), **All features**. With the
  groups folded and the Account section, that is 9 links before anything is unfolded (a unit test keeps it at 10 or fewer).
- **COLLABIZ groups** (all folded; the same on the web sidebar, the web top menu and the app's Profile tab):
  - **Find work:** Opportunities, Tenders, Business offers, Leads & protection, Earn by referring
  - **My deals:** Collaborations, Teams & partners, Projects, Small jobs, Commitments, Spare capacity, Buy together, Trade & barter
  - **Money:** Earnings, Invoices & P&L, Proof of work, Invest together
  - **Network:** Community, Global, Performance & learning
- **Unite World** (`/unite-world`, plus every page of its modules). Its own sidebar replaces the COLLABIZ one:
  - **Back to COLLABIZ**, Unite World home
  - **Unite businesses:** Unite businesses, Sell Unite products, Industry Club, Powertek products, Start a business
  - **Energy:** Unite Solar, Green energy market, Power & business tie-ups, Energy savings calculator
  - **New ventures:** Start a venture with AI, New product ideas
  - **Unite network:** Unite Club
  - **Yours:** My tasks, Messages & meetings, My earnings (opens COLLABIZ → Money)
  - A green bar on every Unite World page says where you are, that earnings stay in COLLABIZ, and links Back to COLLABIZ.
  - The Unite World home shows real counts from `/ventures` (businesses, open to partners, yours), the businesses open
    to partners now, a card for each Unite tool, and the public Unite Group pages (businesses, Industry Club, catalogue,
    store, group companies, success stories), which used to be the "Explore Unite" top menu.
  - Home has a **Work with Unite Group → Enter Unite World** card. The web top menu has one **Unite World** entry
    instead of "Unite" and "Explore Unite". The phone app's Profile tab has one Unite World row that opens its own screen
    (Unite businesses, Powertek, catalogues, Unite Solar, earnings; the rest is on the web).
  - "Your next steps" on Home still lists actions from both worlds, and the For you shortcuts may point into Unite World.
- **Plain names first, brand names as subtitles.** For example "Earn by referring" (COMEARN), "Energy savings calculator" (POWERROI), "Power & business tie-ups" (POWERTRADE), "New product ideas" (Product Factory), "Trade & barter" (XCHANGE), "My tasks" (ACTION OS). Pages keep their addresses.
- **"What best describes you?"** Nine choices (solar installer/EPC, consultant/agent, manufacturer/supplier, trader/exporter, roof/land owner, business that buys power, investor, store/franchise owner, show me everything). Asked once on Home and changeable on All features. The member's modules then appear first under **For you**, and the other groups fold. Nothing is hidden or locked: the same modules are in the menu either way, and a test checks this for every choice. Stored per user (`user_preferences.persona`, migration 0084; `GET/PUT /v1/me/persona`).
- **All features** (`/features`): every module in plain words, grouped as above, with its pages as links and a search box.
- **Home** starts with **Your next steps** (the first three things that need you, with Show all) and Earnings, then everything that was there before.
- Every page that existed before is still reachable. A unit test fails if any module is missing from the groups, appears twice, or has no description.

**Main businesses and Unite Apps (6 Dec 2026, later).** The Unite World home opens with a tile per main Unite
business: Unite Solar, Unite Powertek, Unite Academy, Unite Exim, Unite Fintech, Unite EV, Unite Biofix, Elwin, UNITIF (industrial and energy parks)
and Unite Manufacturing (the Unite brand products). An "Other" tile appears only if a business has no main business and is not an
app. Below the tiles, one **Unite Apps** strip opens `/unite-world/apps`: every innovation app, labelled with its main
business. The layout lives in `packages/types/src/unite-world.ts` (`UNITE_DIVISIONS`, `UNITE_APPS`).
- `/unite-world/b/<key>` is a main business's page: its own record (partner page, public page, its COLLABIZ area if any),
  then its businesses and its apps. Businesses waiting for regulatory review are not listed; the page says how many.
  Unite Fintech is all regulated, so its tile reads "Waiting for regulatory review".
- Unite Academy, Unite Exim, Unite Fintech and Unite EV are new "coming soon" business records (migration 0085).
  Fintech is regulated. Their existing apps sit under them: Unite Learning, AI Teacher and StartSmart under Academy;
  the payment and finance apps under Fintech; EV Saathi under EV.
- **App features switch.** Every business has `features_enabled` (admin: Unite businesses → a business → About →
  App features). It starts **off** for all apps except Unite Powertek and LeadDNA. While off, the public page is a microsite: what the app will do,
  how to get in touch, and an "app is coming soon" note for apps with no live app of their own. The live COLLABIZ
  panels and the posted-work panel are hidden, and an enquiry cannot point at a hidden listing.
  These stay on (Unite's choice): solar quote forms, brand dealer sign-up, the Biofix register, and property and course listings.
  Every list shows apps as **App live** or **Microsite only**. Switching is audited (`venture.updated`).
- Phone app: the Unite World screen lists the main businesses and a Unite Apps row.

**Unite businesses merged into Unite World (6 Dec 2026, later).** "Unite businesses" is no longer a separate module:
the module is now **Unite World** itself (home `/unite-world`). Its sub-pages are Home, All Unite businesses (`/ventures`),
and Unite Apps. They show as the page's tab bar and under the Unite World item in its sidebar. Pages moved to where they
belong: **BIZO** (business intelligence) and **Property sales** (Real Bricks, ProDeal) are under Unite Apps → "Use now in COLLABIZ". **Solar desk**
is a tab of Unite Solar. **Run a Unite franchise** is a tab of Sell Unite products. Each main business page also lists its own
COLLABIZ tools ("Work with …"). For example, Unite Solar lists the partnership, Solar desk, the energy savings calculator,
the green energy market and power tie-ups; Powertek lists its products; Unite Manufacturing lists selling, franchise and Industry Club. The tool group that was called "Unite businesses" is now **Sell & partner** (Sell Unite products,
Industry Club, Powertek products, Start a business). The Unite World home has one banner, a line with the counts and
the two main actions (All Unite businesses, Sell Unite products), then the business tiles, Unite Apps and the tools.
The separate "Open to partners now" list is replaced by a link in that line. On the public site, the
"Unite businesses" menu is now called "Unite World". The phone app uses the same names.

**One menu and one New button (6 Dec 2026, later).** Signed in, the sidebar is the only menu. The second top menu bar
(My workspace, Find work, My deals… "Explore") and the "Apps and modules" grid in the header were removed: they listed the
same modules again. **All features** is the full list, and the Home "More" tile opens it. The **+ New** button in the sidebar is the
one place to create something, and each create action has one name everywhere. The menu item and the button on the page
read the same: Publish an offer, Say what you have or need, Register a lead, Register energy, Start a business, Start a pool,
Post work, Offer spare capacity, Create a team. The public site keeps its top menu; its Unite World menu is now grouped
like the app: Main businesses, Unite Apps (BIZO, LeadDNA…) and Products & property.

Tests: the browser suites "Unite World", "Simple navigation" and "Clear app", `apps/web/test/access.test.ts` (every module placed once; every role keeps the same modules), `apps/api/test/stage15.e2e.ts` (role saved per user), plus updated home-page checks. The accessibility scan now includes `/start`, `/partner-with-unite`, `/club` and `/how-it-works`.
