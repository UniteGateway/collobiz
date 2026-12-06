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

- **Top of the menu:** Home, My tasks, Messages & meetings, **All features**.
- **Groups** (the same five on the web sidebar, the web top menu and the app's Profile tab):
  - **Find work** (open): Opportunities, Tenders, Business offers, Leads & protection, Earn by referring, New product ideas, Start a venture with AI
  - **My deals** (open): Collaborations, Teams & partners, Projects, Small jobs, Commitments, Spare capacity, Buy together, Trade & barter
  - **Money** (folded): Earnings, Invoices & P&L, Proof of work, Invest together
  - **Unite** (folded): Unite businesses, Unite Solar, Powertek products, Sell Unite products, Industry Club, Green energy market, Energy savings calculator, Power & business tie-ups, Start a business
  - **Network** (folded): Unite Club, Community, Global, Performance & learning
- **Plain names first, brand names as subtitles.** For example "Earn by referring" (COMEARN), "Energy savings calculator" (POWERROI), "Power & business tie-ups" (POWERTRADE), "New product ideas" (Product Factory), "Trade & barter" (XCHANGE), "My tasks" (ACTION OS). Pages keep their addresses.
- **"What best describes you?"** Nine choices (solar installer/EPC, consultant/agent, manufacturer/supplier, trader/exporter, roof/land owner, business that buys power, investor, store/franchise owner, show me everything). Asked once on Home and changeable on All features. The member's modules then appear first under **For you**, and the other groups fold. Nothing is hidden or locked: the same modules are in the menu either way, and a test checks this for every choice. Stored per user (`user_preferences.persona`, migration 0084; `GET/PUT /v1/me/persona`).
- **All features** (`/features`): every module in plain words, grouped as above, with its pages as links and a search box.
- **Home** starts with **Your next steps** (the first three things that need you, with Show all) and Earnings, then everything that was there before.
- Every page that existed before is still reachable. A unit test fails if any module is missing from the groups, appears twice, or has no description.

Tests: the browser suites "Simple navigation" and "Clear app", `apps/web/test/access.test.ts` (every module placed once; every role keeps the same modules), `apps/api/test/stage15.e2e.ts` (role saved per user), plus updated home-page checks. The accessibility scan now includes `/start`, `/partner-with-unite`, `/club` and `/how-it-works`.
