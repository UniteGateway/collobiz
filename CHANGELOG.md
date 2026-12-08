# Changelog

All notable changes to COLLABIZ. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); stages from Master Book §8.

## [Unreleased]

### BIZO and Property sales dashboards
- BIZO (inside COLLABIZ) is now a branded dashboard: BIZO hero with log-in and sign-up, four figures (customers ready for BIZO, with outreach consent, last sent to BIZO, your industry), quick actions, a picture of how leads move between BIZO and COLLABIZ, and what BIZO does
- Property sales is now a Real Bricks · ProDeal dashboard: projects open to you, units available, your buyers on hold, commission on sold units; your buyers as a pipeline (on hold, booked, sold); project cards with photos and an availability bar
- Each project page has a unit map coloured by status (available, your buyers, held by others, booked or sold)
- Every figure comes from your own COLLABIZ data; nothing is estimated

### Unite Apps: each app has its own page design
- Every Unite App page is now designed for what the app does, in nine styles: software (dark, product window), energy (warm, sloped photo, feature strip), shopping (bright, phone picture), media (full-screen photo, dark programme), learning (soft, speech bubbles), work (photo with floating card), property (full photo with a card), community (warm, round photo) and finance (navy, at-a-glance panel)
- Each page uses the app's own logo, brand colours, photo, features and steps; text colour on brand colours is chosen for contrast
- The product-window and phone pictures are labelled "Illustration": they are built from the app's feature list and show no figures or user data
- 19 new Pexels photos so each app's photo matches what it does (credits in `apps/web/public/photos/CREDITS.md`)
- Businesses that are not apps (for example Unite Cement) keep the standard page

### New look: corporate design, simpler menus, phone first
- New typeface (Inter, OFL licence) and a refreshed design layer: cleaner cards, headings and buttons
- Site header rebuilt: five menus (Business deals first, then Unite World, Partner & earn, Industry Club, Company) with Board Rooms, Sign in and Get started on the right. Only one menu is marked as the current section
- Phone and tablet: a full-screen menu with Business deals and Board Rooms as quick cards, the menus as an accordion, and Get started / Sign in buttons at the bottom
- Home page: a split hero (message and photo) with "Join as a partner" and "Collab with us", followed by four cards: Business deals, Board Rooms, Find work, Sell Unite products
- Signed-in app: the sidebar now shows labels by default (it can still be folded to icons); on phones a bottom bar gives Home, Deals, Rooms, Messages and More; page banners are shorter on phones

### Screen registry moved to the admin console
- The internal screen list (every route, access rule and build status) is no longer on the public site: `/registry` now shows "page not found". The Unite team finds it in Admin → Operations → Screen registry (`/screens`)

### Clearer names
- "Business Offers" is now "Business deals" everywhere (web menu, pages, mobile, admin, notifications), the same name visitors see in the site header. Web addresses are unchanged
- "Publish an offer" is now "Post a deal"; "My offers" is now "My posted deals"
- "My Industry Club board" is now "My Industry Club", so "board" means only Board Rooms
- Sharper one-line menu descriptions for items that overlapped: Business deals, Opportunities, Tenders, Collaborations, Teams & partners, Board Rooms, Industry Club, Unite Club, Invest together

### Board Rooms
- Anyone with a business account opens a board room for a deal, project, investment or general business talk: open (listed, join with the owner's approval), invite only, or one-on-one
- Confidential rooms record each member's agreement to confidentiality before they come in
- Discussion stored encrypted; proposals the other side accepts or declines; "Go live" starts a U meet call for every member
- After signing: "Open board room" on an executed agreement makes one private room for both businesses
- Links: site header, home hero, footer, app menu (My deals), the deal dashboard's Board room section
- Migration 0088; docs: `docs/board-rooms.md`; tests: API `board-rooms.e2e.ts`, browser suite "Board Rooms"

### Business deals and Collab with us
- Home page: Business deals section with the live count, counts by deal type, the newest deals and a Connect button; "Collab with us" and "See business deals" buttons in the hero, and "Collab with us" in the closing section
- Connect: an expression of interest (reference EOI-…) the deal owner accepts or declines; contact details are shared only after acceptance
- Manual entry by the Unite team (Admin → Business deals → Add a deal): live at once, marked "Added by the Unite team"
- Deal agent (Admin → Deal agent): reads approved public pages (notice boards, "dealers / partners wanted" pages), honours robots.txt, drafts deals with their source link into the checks queue; a person must confirm the source before approving
- Every deal shows where it came from (member, Unite team, AI agent)
- Migration 0086; docs: `docs/business-deals.md`; tests: API `business-deals.e2e.ts`, browser suite "Business deals"
- Business deals page (`/deals`): every live deal by category, with search; investment, payback and risk band on each card. Opened from the home hero and the site header
- Deal dashboard (`/deals/:id`): return chart from the owner's figures (checked by the Unite team or not), risk meter with every factor listed, securities and protections, market study with sources, documents vault with per-file access (anyone / signed-in / after interest is accepted), pictures and videos, expert advice booked in U meet, and Connect
- Dashboard editor for the deal owner's admins and the Unite team (`/deals/:id/edit`); Admin → Expert sessions
- Migration 0087; tests: API `deal-room.e2e.ts`, browser suite "Deal dashboard"

### Own server
- `infra/pilot/check-server.sh`: read-only check of system, CPU, memory, disk, chip, ports 80/443, internet, public IP, router/NAT and DNS
- `setup.sh --tunnel`: Cloudflare Tunnel for a server at an office or home (no public IP or port forwarding; Caddy bound to the server itself; admin IP limits use the visitor's real address)
- `setup.sh --firewall`: ufw allowing only SSH, 80 and 443 (UDP 10000 with U meet)
- Daily verified backups (`infra/pilot/backup.sh --verify`, 03:00, 14 days kept); `--no-backups` to skip
- Fix: demo administrators could not sign in on a new server (demo data encrypted with the development key); setup re-encrypts it with the server's key
- Docs: clone `main`; Cloudflare Tunnel steps; backups; what was tested

### Unite World
- One menu when signed in: the second top menu bar and the apps grid are gone (All features lists everything); one + New button whose actions have the same names as the buttons on their pages; public Unite World menu grouped as Main businesses, Unite Apps, Products & property (descriptions corrected for ZUPPO, ProDeal and Prizo)
- Unite businesses merged into Unite World: one module, "Unite World" (Home, All Unite businesses, Unite Apps, BIZO, Solar desk, Franchise, Property sales); the tool group is now "Sell & partner"; one banner on the Unite World home with a counts line; the public "Unite businesses" menu is now "Unite World"
- BIZO and Property sales under Unite Apps ("Use now in COLLABIZ"); Solar desk is a tab of Unite Solar; Run a Unite franchise is a tab of Sell Unite products; each main business page lists its own tools
- Fix: a public page no longer fails with "not a member of the requested organization" when the browser still holds an organization from an earlier sign-in
- Main business tiles on the Unite World home: Unite Solar, Unite Powertek, Unite Academy, Unite Exim, Unite Fintech, Unite EV, Unite Biofix, Elwin, UNITIF, Unite Manufacturing (Other only when needed), each with its own page `/unite-world/b/<key>`
- Unite Apps (`/unite-world/apps`): all innovation apps apart from the main businesses, labelled with their main business and "App live" or "Microsite only"
- Per-app "App features" switch for Unite admins (`unite_ventures.features_enabled`, migration 0085), off for every app except Unite Powertek and LeadDNA: unfinished apps show as a microsite; quote forms, dealer sign-up, the Biofix register and property/course listings stay on
- New coming-soon businesses: Unite Academy, Unite Exim, Unite Fintech (regulated), Unite EV
- Tests: API (gating, switch, hidden listings cannot be enquired about), web unit test, browser suite "Unite World · main business tiles"
- Unite World: a separate space for working with Unite Group, with its own green menu and a "you are in Unite World" bar; 12 Unite tools inside (Unite businesses, Sell Unite products, Industry Club, Powertek, Start a business, Unite Solar, green energy, POWERTRADE, POWERROI, Venture AI, Product Factory, Unite Club)
- COLLABIZ menu cut to 9 links before unfolding: Home, My tasks, Messages, Unite World, All features, four folded groups (Find work, My deals, Money, Network) and Account
- Money stays in COLLABIZ; Unite World links to My earnings. One Unite World entry replaces "Unite" and "Explore Unite" in the top menu
- Unite World home (`/unite-world`) with real business counts, businesses open to partners, a card per tool and the public Unite Group pages; Enter Unite World card on Home
- Phone app: one Unite World row opening its own screen
- Tests: unit test (two worlds, short menu, money kept, way back), browser suite "Unite World" (desktop and phone)
- Fix: a Unite brand product added later by an admin (for example Unite Tiles) now sits under Unite Manufacturing instead of making an "Other" tile appear

### Clear app: one sentence, five groups, plain names
- Menu regrouped by task: Find work, My deals, Money, Unite, Network, on the web sidebar, web top menu and the app's Profile tab
- Plain names first, brand names as subtitles (Earn by referring · COMEARN, Energy savings calculator · POWERROI, New product ideas · Product Factory…)
- "What best describes you?" (nine roles) puts the member's tools first under For you; nothing is hidden. Migration 0084, `GET/PUT /v1/me/persona`
- New All features page (`/features`) lists every module with its pages and a search box
- Home starts with Your next steps and Earnings
- Tests: every module placed exactly once with a description; every role keeps the same modules; role saved per user; browser suite "Clear app"

### Unite Product Factory (Phase 1)
- New products from real demand: a catalogue of base products × energy options (solar, solar + battery, hybrid, wind–solar, Powertek controls) × markets, scanned daily against approved opportunity-feed notices and open member demand pools
- Evidence linked to each idea; demand-signal score (not a forecast); solar sizing only from loads and sun hours entered with their source; starter catalogue has none filled in
- Concept drafts by the self-hosted Ollama model (or Claude, or a labelled template) for the top ideas; staff shortlist, publish or reject; members see published ideas and register interest by role; hand-over to Venture AI as a draft opportunity with its evidence
- Web `/product-factory`, admin Product Factory page, migration 0083, docs/product-factory.md; unit tests (7), API tests (6) and a browser journey with synthetic notices
- Fix: saved feed pages (tests and offline demos) now expire by their capture date, so feed tests no longer fail as the calendar moves on

### Unite Solar HT leads (confidential)
- Protected workspace under Unite Solar for the DISCOM HT consumer list. To open it, a person needs an administrator grant (viewer, agent or manager, by circle) and the module password. The unlock is time-limited, failed tries are rate-limited, and removing access or changing the password signs people out
- Encrypted personal fields; contacts masked until revealed with a reason; append-only access log (DB trigger); no export; admin delete-all
- Segments (open access, project leasing, rooftop EPC) with editable rules; approximate consumption and plant size; site visits with outcome, existing solar, roof area and GPS; satellite view from coordinates; automatic proposals (EPC rate card, leasing, open access) with print to PDF
- Migration 0082; docs/unite-solar/ht-leads.md; API tests (7) and a browser journey use invented data only

### POWERROI: renewable energy investment calculator
- New engine package `@collabiz/powerroi`: solar, wind, generation cost and LCOE, standalone BESS (charging sources, ageing, replacement), hybrid hour-by-hour balance with delivered CUF, IEX time-block dispatch, bank finance, 25-year cash flows, IRR, NPV, DSCR, captive and group captive, BOOT/RESCO/leasing, sensitivity and comparison. 30 formula tests reproduce every figure in the blueprint
- Web calculators with instant results, saved projects and scenarios, comparison, Excel export with live formulas, A4 report, DPR outline and investor proposal, and Convert to Business Opportunity (member chooses what to share; opens a draft offer)
- API with organisation sharing, admin-managed default assumptions and report history; migration 0081

### Business Intelligence Engine: more sources
- ADB proposed projects (official RSS): the Asian Development Bank's financing pipeline, which turns on the Investment agent; pipeline items expire 14 days after ADB stops listing them
- Member posts in Discover: marketplace opportunities the member may see and open Unite offers sent to their company, opened inside COLLABIZ (web and mobile); these feed the Partnership, Commission and Market agents (8 of 12 agents now working)
- Checked and not used: ADB tender RSS (out of date), UNGM (no public feed), EBRD (no public feed), AfDB (refuses automated visitors), IBBI auction notices (login required)

### Large footer: social icons and app download
- All social networks shown as large brand-coloured icons; networks without an official link are dimmed with "Soon" and are not links; WhatsApp uses Unite's contact number until set
- "Get the COLLABIZ app" buttons (Google Play, App Store) that read "Coming soon" until admins enter the store pages (Admin → Website content → App store links; official store hosts only)

### U meet: self-hosted video with token sign-in
- Optional Jitsi Meet services in the single-server setup (`setup.sh --meet <domain>`, profile `meet`, pinned release, HTTPS via Caddy, UDP 10000)
- Signed per-meeting join tokens: only invited attendees join, the organiser moderates, and tokens expire 30 minutes after the meeting; plain links remain for testing
- Website build carries the meeting host for its security policy; docs list the remaining Unite content (social accounts, YouTube videos)

### Self-hosted AI (Ollama, optional)
- `AI_PROVIDER=ollama` with `OLLAMA_URL`: one shared AI client (`common/llm.ts`) for Claude and Ollama, used by the Finder free-text reader, Venture AI agents (₹0 per-use cost), bill photos (with an optional vision model) and the opportunity engine
- English AI summaries (labelled drafts) for foreign-language TED notices, at most 30 per run, written once per notice version (`BIE_AI_SUMMARIES`); migration 0080
- Optional `ollama` service (profile `ai`, private network) in the single-server compose files; docs/ollama.md; tests with a stand-in Ollama server

### Business Intelligence Engine (phase 1)
- New official API sources: World Bank procurement notices (global open invitations and works/goods awards, with the official contact) and TED EU public contracts (energy CPV codes, values when published). Both read live: 134 and 95 items
- 12 opportunity categories, 12 agents shown with honest coverage (4 working today), quality score 0–100 (information quality, not chance of winning), "Not disclosed" for missing values, per-source daily time (IST), 15-minute deadline checks
- Member feed Discover → Today's opportunities (web, Home and mobile): category chips, country, search, quality breakdown, "why it fits you" from the Finder profile, Form a team (consortium builder pre-filled)
- 08:00 IST personalised digest (one in-app notice per member per day); admin queue shows category, country, value and quality
- Migration 0079; database export refreshed (305 tables)

### Opportunity feed (public tenders and schemes, daily)
- Daily reading (after 06:30 IST) of approved official sources — SECI tenders, CPPP latest active tenders, PM Surya Ghar — with robots.txt honoured, deduplication, updates and automatic expiry
- Admin → Opportunity feed: sources on/off with recorded approval, publish-without-review switch (off by default), Run now, review queue with bulk approve/reject, run history; administrators notified of new items
- Members see approved items with source, date found and official link on Projects & Tenders, Unite Solar → Projects and in the Smart Collab Finder ("From official sources")
- SECI read live (16 open tenders); CPPP and PM Surya Ghar refuse connections from outside India — run the server in an Indian region
- Vercel deployment (website and admin on Vercel, API server behind a secret-gated HTTPS front door) and fix for empty optional settings

### WhatsApp Collab, Trust Score, Bill to proposal
- Trust Score (`/trust`): one explainable 0–100 score per business from records on COLLABIZ (identity, delivery, payment, agreements, reviews, tenure, disputes), tips to raise it, daily history; badges on Finder offers and for programme managers; not a credit rating
- WhatsApp Collab (`/profile/whatsapp`): link a number with a one-time code; find collaborations, see explained matches, apply with consent, track applications and see the trust score from WhatsApp — same rules as the web; signed Meta webhook, STOP/START, message log, in-browser preview; sends only when the Cloud API is configured
- Bill to proposal (`/solar/proposal`): photo/PDF bill (photos read by the configured AI model, marked and checked), kit/EPC/PPA side by side from the rate card with a suggested option, then the proposal
- Single-server deployment: `infra/pilot/setup.sh`, `database/`, Docker build fix, `docs/deploy-single-server.md`

### Smart Collab Finder and Unite Solar microsite
- `/collab` is now the Smart Collab Finder: what you do (23 types), why (18 goals), what you have (19 resources with optional details), free text with dictation; results update as you choose and explain every match; saved, versioned searches with alerts; My applications (see docs/collab-finder.md)
- Two-layer matching: deterministic eligibility on the member's own selections, then fit points with reasons; text (keyword rules or a configured AI model) only widens ranking; live Business Offers with the same visibility rules
- Programme applications with consent, reused KYB profile, only missing questions asked, one live application per programme, manager review with notes, append-only history, ACTION OS items and notifications; nothing is approved automatically
- Admin → Collab programmes: edit, publish, open with recorded approval, image upload, weights, capacity, applications and analytics
- Unite Solar microsite: overview with 8 ways to join, rate-card estimate (`GET /solar/estimate`), real dashboard and quick actions, opportunities; join, get solar / power, proposals, projects, investment & JV and My Unite Solar pages; franchise plans moved to `/unite-solar/franchise`; previous Collab hub moved to `/collab/have-need`

### COLLABIZ COMEARN — Opportunities to Earn
- Part 3: Unite review before publishing (negotiation, Unite margin, release; members see the net rate; margin recorded per commission), ratings after payment, Unite Guaranteed badge gated on legally reviewed terms, labelled sample listings. Migration 0075.
- Part 2: reverse commission marketplace (customer requirements + sealed bids + selection), team formation with suggested members and an agreed commission pool with allocations, reputation from recorded activity, CRM hand-off, labelled sales-assistant drafts, admin featuring, TDS certificate number, links from Venture AI / Franchise / XCHANGE / Trade, native mobile screens for members. Migration 0074.
- New core app: verified companies offer commissions (10 opportunity types; percent, fixed, milestone or recurring); members join by accepting a generated, fingerprinted commission agreement, register protected leads and follow an 8-stage tracker; companies verify payment, approve and record transfer with TDS; server-computed commission ledger, disputes with COLLABIZ rulings, earnings alongside the Unite ledger, admin console (platform fee off by default and gated on legal review; regulated sectors need a licence). Menu entry, Home tile. Migration 0073. See docs/comearn.

### COLLABIZ VENTURE AI — Global Business Creation Engine (Phase 1–2 foundation)
- Phase 3: participation terms per member (earning model, term, territory, IP, exit) → draft MoU in Contracts using the existing review and signing flow; revenue shares capped at 100%; equity/investor terms flagged for legal and securities review. Migration 0072.
- Phase 1 audit and integration plan; deterministic engines (weighted scoring with mandatory-check override, five-year financial model with sensitivity, Solar Conveyor PV/battery sizing, transparent role matching); `vai_*` tables (migration 0071); opportunity → Unite approval → Venture Room API with consent-based invitations, tasks, human approvals and AI agents (rules templates until a Claude key and budget are set; kill switch; run log with cost); member screens, admin console and six Sample pilots. See docs/venture-ai.

### COLLABIZ POWERTRADE — Do Business. Save on Power. Grow Together.
- New collaboration layer (COLLAB → Energy & Business Tie-Ups): join wizard, electricity profile, contributions, power comparison through the Power Lab engine (eligibility, provenance, objectives), energy + business and reverse matching, six collaboration models with documents, tax review and attributed workflow, benefit ledger with verification, collection and approved allocation, finance summary and calculator, admin review page, microsite section, ACTION OS connector, feature flag. Migration 0070. See docs/powertrade.
- Design v5: Apple type, navy sidebar, solid phone menu, vector logo, member home redesigned; cover figures removed.

### Unite Club
- A business club with local chapters (like Rotary, Lions or BNI): propose and approve chapters, apply with one seat per business category, officers and roles, chapter meetings with U meet rooms, RSVPs, service hours, consent-based referrals with member-reported business won. Public landing and chapter pages; members' dashboard; admin approvals. See docs/unite-club.md.
- UNIECO microsite filled from the Eco-Living Catalogue (range, Mighty Mug, benefits); brand products gain admin-editable range and benefits.

### Website content, guide chat, U meet and page redesign
- Admin-managed social links in a large footer on every page and a strip on signed-in pages; YouTube video library placed on pages, products and modules.
- COLLABIZ guide chat on every page with handover to the Unite team (Admin → Guide chats).
- U meet: instant meetings, video embedded in the room (Jitsi), attendee-only meeting chat.
- Public inner pages redesigned with photo heroes, mosaics and photo cards, each module with its own colour and layout.
- UNIECO eco tableware added as a Unite brand product. See docs/website-content-guide-umeet.md.

### Sunora Paints by Unite Group (2026-11-24)
- Sunora Paints added as a Unite brand product (sunora. microsite) with the Sunora logo and the Sunora Luxe tin as its product photo; dealer/store/franchise/manufacturer applications, matching and dealer routing as for other brand products. Brand products now carry a logo and product photo (admin form, directory tiles, partner cards). Migration 0065.

### Simpler, clearer site (2026-11-24)
- Organised around four paths — Buy from Unite, Sell Unite products, Grow my business, Earn as a partner — on the home page and a new /start page. Public header cut from 11 links to 5 with one Get started button; home page cut from 12 sections to 7 (detail moved to How it works and the footer); member menu regrouped with the long tail folded. No page removed. See docs/navigation.md.

### Add Unite brand products from one admin page; customers routed to local dealers (2026-11-24)
- Admin console → Unite brand products → Products: one form (name, web address, description, buyers, partner roles, matching rules, features, steps, OEM, colours); publishing creates the microsite, web address, partner applications, matching, dealer CRM and home-page listing without code changes. Products are now data (table brand_products, migration 0064).
- Buyers' enquiries on a brand microsite go straight into the CRM of the approved partner for their area (with consent), else to the Unite team.

### Unite brand products and channel partners (2026-11-24)
- Unite Cement, Steel, Ply, Carpets and Furniture microsites (cement., steel., ply., carpets., furniture.) with internal OEM manufacturer records (public only when a super admin allows). Distributor / dealer / store / franchise / manufacturer applications on every product microsite, the home page and /partner-with-unite; rules-based matching agent with reasons; admin review (shortlist, approve with territory, decline with reason); dealer dashboard with a product-tagged sales CRM. Migrations 0062–0063. See docs/unite-brand-products.md.

### BIZO connected by file, linked to bizo.one (2026-11-24)
- Pricing removed from the BIZO microsite. Start free / Log in open the BIZO app (leaddna.bizo.one); every feature links to its bizo.one page; BIZO industry pages linked. Members' BIZO page: app links, industry link, partner links, lead exchange both ways (customer import; BIZO-ready CSV export that withholds contacts without outreach consent, neutralises formulas, audited). BIZO on Industry Club boards for trading and exports.

### Unite Biofix — Bio-CNG and green hydrogen microsite (2026-11-23)
- Biofix becomes the Bio-CNG and green hydrogen business: microsite with features, workflow, public programmes (facts only) and a validated register (feedstock type and tonnes/day, land, Bio-CNG/manure/hydrogen offtake, EPC/O&M partners) with live totals. Industry Club: new Bio-energy choice and Bio-CNG / green hydrogen power requests, counted as Biofix demand. Migration 0061.

### Wave 3 — 17 Unite businesses connected (2026-11-23)
- Live module feeds on the pages of EV Saathi, ELWIN, SOCPOST, PRIZO, Unite Biofix, Unite Aqua (items a visitor can ask about, routed to the business and the listing owner without contact details); WAKIN, VIDPLAY, 99Films and MoveOn post real micro-contracts; Help Today, Goodtime, WITHME, WEEKEND, iBrain, U meet and Nano Bazar show live counts from Community, Announcements, ACTION OS, Meetings and Business QR. Admins see the listing on each enquiry. No business is "link only" any more.

### Industry Club: virtual agreements, legal drafts, Terms and Conditions, global reach (2026-11-23)
- Five versioned legal drafts (Club terms, Brand Licence & OEM Supply, mutual NDA, international distribution, collaboration MoU), with a counsel-approval record per version and a pilot-draft notice until approved.
- The brand licence is issued on Unite approval and signed online by both parties; the product is listed only after both sign. Members send each other agreements by club code, in any country, with a choice of law and forum.
- Members, products and markets can be anywhere in the world (ISO countries, currency, made-in). Public pages: `/club/terms`, `/club/legal`. Migration 0060.
- Fixed: the production setup check now ignores Club templates, and the setup test reflects the 48 Unite businesses (BIZO).

### Unite Industry Club (2026-11-23)
- The join module becomes the Unite Industry Club: sell under the Unite Powertek brand (OEM), with Unite review (four checks, including a signed brand licence) that lists approved products in the Powertek catalogue for every partner to sell; free-power offers with products; buy-power requests handled by the energy desk; opt-in public member pages; admin console page. Migration 0059. See `docs/unite-industry-club.md`.

### Join as any industry + My collaboration board (2026-11-23)
- Public `/join` wizard: industry, then ways to collaborate with Unite Group (free power, solar-integrated products, EPC, barter, trading, exports/imports, promoting Unite businesses, property, work, learning, launch); choices are kept through sign-up.
- `/board`: one live card per choice, matched Unite businesses and member offers with reasons, peers in the same industry. Table `collab_join_profiles` (migration 0058). See `docs/join-any-industry.md`.

### Stage 12 — Commission ledger & finance (2026-11-06)
- Commission policies (two-person activation), agreements with frozen hashed terms, a ledger earned only on customer payment, dual approval, payout requests, idempotent single-use settlements, tax records, holds/reversals, commission and payment disputes, and feature-flagged finance introductions; screens 027, 095–104, 135, 138, 157–159 (web/admin) and 095/100/158 (native).
- Fixed: lead-evidence seal hash omitted nested fields; all JSON hashes now use canonical JSON (jsonb-safe). Opportunity map now queries located listings server-side.

### Stage 11b — Trading & procurement (2026-11-06)
- Supplier products, buyer requirements, threaded enquiries with exclusive-distributor routing, private quotations with buyer-only comparison, purchase orders (locked once issued, append-only history), shipping with line-by-line goods receipt and proof of delivery, distributor territories with overlap checks, and evidence-backed claims with escalation; screens 085–094 (web) and 088 (native).
- Changed: global API rate limit is configurable (`API_RATE_LIMIT`); deployment requires `X-Forwarded-For` from the load balancer.

### Stage 11a — Project execution (2026-11-06)
- Projects started from executed contracts: baseline approval, milestone planning, subcontractor allocation, site updates with photos (web + native), materials, versioned documents, quality/safety inspections with NCRs, owner-only evidence-based certification, invoicing, payment recording, hashed completion certificate and closure, with an append-only change log; screens 075–084.
- Fixed: PATCH endpoints (tender, catalogue item, CRM customer, milestone) silently reset omitted fields to schema defaults; new `patchOf()` helper.

### Stage 10 — Contracts & document vault (2026-11-06)
- LOI, work order and contract drafted from the tender award; versioned drafts, two-person approval, approved versions locked by a database trigger, hash-bound click-to-sign by both parties, amendments that supersede on execution, termination; documents & agreements vault; screens 074 and 148.

### Stage 09 — Tenders, RFQs & sealed bids (2026-11-06)
- Tender lifecycle (draft → publish → close → open → technical → commercial → negotiation → award/cancel) with encrypted, hash-sealed two-envelope bids, seal verification at opening, evaluator conflict-of-interest checks, staged envelope disclosure, weighted comparison, negotiation with versioned price revisions, and platform oversight; screens 065–071, 073 (web) and 137 (admin).
- Fixed: web/admin `useQuery` loading flag was briefly false when a dependent path became available, crashing pages that read the data.

### Stage 08 — Partner matching & teams (2026-11-06)
- Partner directory, find partners, explainable consent-gated match suggestions, collaboration teams and consortiums with invitations, NDA signing, roles, versioned commercial sharing proposals, activation and NDA-gated workspace; screens 055–064, 124, 154–156 and native 059.

### Stage 07 — CRM & pipeline (2026-11-06)
- Customers, deals with versioned stage moves and activity audit, follow-up tasks with calendar, activity centre, lead conversion timeline; leads auto-open deals; screens 028, 030, 052–054 (web) and native 030/053.

### Stage 06 — Lead protection & Unite-first routing (2026-11-06)
- Protected lead registration with sealed evidence, consent checks, evidence-based duplicate review, 90-day protection, Unite-first review with business-hours SLA (pause/escalate/auto-release policy), consent-gated release to the partner exchange, verifiable certificates and ownership disputes with appeal; screens 026, 043–051, 132–134, 151–153 (web/admin) and native 026/043/048/050/051/151.

### Stage 05 — Opportunity marketplace (2026-11-06)
- Marketplace with audience-specific visibility, search, categories, map, eligibility, idempotent applications, saved searches with alerts, explainable recommendations, dashboard KPIs, public RFQs and Unite route-A publishing; screens 006, 009, 023–025, 031–038, 040–042 (web) and 023/031/036/042 (native).

### Stage 04 — Catalogue (2026-11-06)
- Group companies with legal entities, business units, catalogue with visibility and price-disclosure rules, success stories; screens 004, 005, 008, 039, 128, 136.
- Fixed: unique-constraint conflicts in transactions returned 500 instead of 409.

### Launch-readiness audit (2026-11-06)
#### Added
- `docs/launch-readiness-report.md` (verdict NO-GO), `docs/deployment.md`, `docs/runbooks/backup-restore.md`, `.env.production.example`, `apps/mobile/eas.json`, `infra/backup/{backup,restore}.sh`, `scripts/a11y-scan.mjs`.
#### Fixed / Security
- `multer` upgraded to 2.5.0 (high-severity DoS advisory).
- Web/admin `/api/v1` proxy now resolved at runtime (container images failed with 500).
- WCAG 2.2 AA: accessible muted-text and action-green tokens; invalid ARIA on homepage chips.
- Oversized bodies return 413; CSP + HSTS on web/admin; Swagger UI off in production; demo seed refuses production; backups written with mode 600; Docker builds accept a corporate CA.

### Stage 03 — Onboarding and KYB (2026-11-06)
#### Added
- Partner onboarding 013–022 (web + native), KYC/KYB private document upload with validation, scanning and signed links, encrypted bank & tax profile, agreement e-acceptance with evidence, idempotent submission.
- Admin verification queue and dossier (130), risk & compliance centre with automatic flags and four-eyes clearing (131), privacy & data rights (149), partner profile (143).
#### Fixed
- Resubmission possible after a document rejection; prefilled forms overwriting input; unsignable short agreements; raw rate-limit message; 390 px overflow of hashes.

### Stage 02 — Identity, tenant permissions and security (2026-11-06)
#### Added
- Registration, login with lockout and rate limiting, rotating refresh tokens with reuse detection, email/SMS OTP, TOTP MFA (mandatory for admins), password change, session management, team invitations.
- Tenant context validated against memberships; capability-based authorization; admin capabilities require MFA-verified sessions.
- Screens 011, 012, 129, 141, 144, 145 (web/admin) and native mobile 011, 012, 145; baseline 023.
- Admin user/role management with reasons and self-privilege protection; audit browser with hash-chain verification; security summary.
- Demo seed data; OpenAPI export (`docs/api/openapi.json`).

### Stage 01 — Repository foundation and design system (2026-11-06)
#### Added
- Monorepo (pnpm): API (NestJS 11), web + admin (Next.js 16), mobile (Expo SDK 58), shared `types`, `ui`, `config` packages.
- COLLABIZ design system: brand tokens from the approved logo, responsive stylesheet (1440/1024/768/390/360), accessible components with loading/empty/error/permission-denied states; token parity web ↔ mobile.
- Shared domain package: roles/capabilities, 15 state machines, Zod schemas, SLA business-hours calculator, duplicate scoring, commission calculator, explainable matching, reputation scoring, 165-screen catalogue.
- API foundation: auth/tenant guard, CSRF double-submit, throttling, hash-chained audit log, idempotency keys, private storage with signed URLs and scan hook, mail outbox, health/meta endpoints, OpenAPI.
- Public screens 001, 002, 003, 007, 010 (contact enquiries API); design-system preview; live screen registry.
- CI workflow, Docker images, docker-compose; Playwright smoke tests.
- Requirements index, architecture, assumptions/blockers, screen registry (CSV + Markdown).
