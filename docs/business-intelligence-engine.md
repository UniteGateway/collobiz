# COLLABIZ Business Intelligence Engine (BIE): phase 1

BIE turns official public sources into a daily feed of real opportunities, each one sourced, scored and matched to
members. It uses no paid AI API: readers, classification, scoring and matching are plain rules you can read in the code.
An optional self-hosted model (Ollama) adds English summaries of foreign-language notices.

## What is built (29 Nov 2026)
| Part | Status |
|---|---|
| Source registry: each source has an agent, a region, how reliable it is and its daily time (IST) | ✅ `web_sources` (Admin → Opportunity feed) |
| **World Bank procurement notices** (official API, global) | ✅ Read live: 134 usable notices from the latest 200 (46 open invitations, 88 works/goods contract awards) |
| **TED: EU public contracts** (official API), energy CPV codes, last 7 days | ✅ Read live: 95 open energy-related tenders |
| CPPP, SECI, PM Surya Ghar (India) | ✅ From the opportunity feed. SECI was read live; CPPP and PM Surya Ghar need a server in India |
| **ADB proposed projects** (official RSS, www.adb.org/rss/proposed-projects): the Asian Development Bank's pipeline of projects being prepared for financing | ✅ Added 30 Nov 2026: 30 projects. These feed the Investment agent. Country, value and dates are not in the feed, so they show as "Not disclosed". Items expire 14 days after ADB stops listing them |
| **Member posts**: marketplace opportunities the member may see (the marketplace's own visibility rules apply) and open Unite offers sent to the member's company | ✅ Shown in Discover with a COLLABIZ link (Partner, OEM, Franchise, Earn). These feed the Partnership, Commission and Market agents |
| 12 categories (an item can have several) | ✅ Tender, Partner, Invest, Export, OEM, Energy, Earn, Franchise, Acquire, Products, Subcontract, Events |
| Standard fields: country, value, quantity, eligibility, official contact, documents, last checked | ✅ Missing values show **Not disclosed**. A value is never guessed from free text |
| Quality score 0–100 (source 30, organisation 25, freshness 15, completeness 15, commercial clarity 15) | ✅ Measures information quality, not the chance of winning |
| Duplicate removal, updates, expiry (closed tenders; contract awards after 60 days) | ✅ Checked every 15 minutes |
| Review before publishing | ✅ Unite approves items, one at a time or in bulk. Auto-publish can be set per source and is off |
| Member feed **Discover → Today's opportunities** | ✅ Web `/discover` (also on Home) and the mobile app. Category chips, country, search, quality breakdown, "why it fits you" |
| Matching to the member (Finder business types and goals, sectors, state) | ✅ Strong / Good / Possible fit, with reasons |
| **Form a team** from an opportunity | ✅ Opens the consortium builder, filled in with the opportunity and its source link |
| 08:00 IST personalised digest | ✅ One in-app notice a day per member who has used the Finder, when new approved items fit them |
| 12 agents shown honestly | ✅ Agents with an approved source show as working; the rest say "No approved source yet". Today 8 of 12 work: Tender, Energy, Investment, Partnership, Commission, Market, Verification, Matching |

## Sources checked and not used (30 Nov 2026)
| Source | Why not |
|---|---|
| ADB tender RSS (via feeds.feedburner.com) | The feed is out of date: its newest entry is from April 2026 |
| UNGM (UN Global Marketplace) | No public feed or API. The notice list loads through internal site calls, and automated reading would amount to scraping |
| EBRD procurement notices | No public feed. Notices load inside a separate portal |
| AfDB procurement | The site refuses automated visitors (403) |
| IBBI liquidation auction notices | The page now requires a login |

## Daily schedule (IST, editable per source in Admin)
| Time | Source |
|---|---|
| 00:30 | World Bank procurement notices |
| 00:45 | TED (EU) energy contracts |
| 01:00 | ADB proposed projects |
| 06:30 | SECI, CPPP, PM Surya Ghar |
| 08:00 | Personalised member digest |
| Every 15 min | Deadline and expiry check |

## What is deliberately not built yet
- **Trade, Acquisition, Event and Innovation agents.** They have no approved official source yet, so they stay off rather
  than show made-up listings. Candidate sources still to be checked for API access
  and licence: UNGM, AfDB, IBBI (insolvency asset sales), India Exim Bank, UN Comtrade (statistics, not leads), stock
  exchange announcements, trade-promotion and embassy event pages.
- **SAM.gov** (US federal contracts) needs a free API key. Add it in the environment settings when wanted. Never paste it
  into chat.
- **GeM** needs its official data access.
- **Raw volume targets (1,000+ a day).** Today's real sources give about 230 a day before review. Volume grows only
  with more approved sources.
- **Translation.** TED titles come in English ("Country – category – original title"). With a self-hosted Ollama
  model (or Claude) and `BIE_AI_SUMMARIES=true`, each foreign-language notice also gets a short English summary,
  labelled as an AI draft. See `ollama.md`.
- **Generated agreements and revenue sharing for teams.** The consortium builder already handles invitations, NDA and
  agreements. BIE only starts the team.

## Business model and growth ideas from the brief: notes before building
These parts of the brief need decisions and legal checks first, so they are not built in this phase:
- **₹9 Starter and ₹99 to ₹1 lakh plans.** Plans and prices already live in Admin → Plans & billing (`platform_plans`). They are
  set there, not in code. The brief's revenue calculator adds up correctly (₹2,34,84,000 a month, ₹90,00,000 in joining fees,
  ₹28,18,08,000 a year), but those are targets, not forecasts.
- **Earning without investment.** Pay commission only on completed, genuine transactions (COMEARN already works this way).
  Never pay commission for recruiting paying members. A paid joining fee combined with recruitment rewards can fall
  under the Prize Chits and Money Circulation Schemes (Banning) Act 1978 and the Consumer Protection (Direct Selling)
  Rules 2021. Get legal advice before launch.
- **Growth agents and outreach.** Contacting people found in directories is regulated by the DPDP Act 2023 and the TRAI
  commercial-communication rules (TCCCPR). Unsolicited WhatsApp bulk messages break Meta's policy. The existing Growth Desk
  already keeps a lawful-basis lead list with opt-out and human approval. Build any outreach on that, opt-in only.
- **₹1 lakh/month Enterprise.** The brief rightly says to sell defined deliverables and service levels, not guaranteed
  sales. Pilot it with a few enterprises before publishing targets.

## Code
- Shared rules: `packages/types/src/bie.ts` (categories, agents, `qualityScore`, `matchOpportunity`, `bieValue`, countries).
- Readers: `apps/api/src/modules/web-feed/parsers.ts` (`parseWorldBank`, `parseTed`, `classify` with categories).
- Service and API: `apps/api/src/modules/web-feed/web-feed.controller.ts`:
  - `GET /bie/today?category=&country=&q=`;
  - `GET /public-notices?category=&country=&minQuality=&sort=`;
  - `POST /admin/bie/digest`;
  - `PATCH /admin/web-feed/sources/:code` with `runAtIst`.
- Database: migration `0079_bie` (new fields on `web_items` and `web_sources`, plus `bie_digests`).
- Web: `apps/web/components/BieFeed.tsx` and `/discover`. Admin: Opportunity feed (agents, category, country, value and
  quality). Mobile: `apps/mobile/app/discover.tsx`.
- Tests:
  - `apps/api/test/bie.e2e.ts` (6), with real saved API answers in `test/fixtures/web-feed/worldbank.json` and `ted.json`;
  - `test/web-feed.e2e.ts` (5);
  - browser test "Business Intelligence Engine · …" on desktop and phone.

## Running it on a server
The server must reach `search.worldbank.org` and `api.ted.europa.eu` (both public, no key). If it sits behind a proxy,
start Node with `NODE_USE_ENV_PROXY=1`. Before production, confirm each publisher's reuse terms. The World Bank and the
EU publish these notices for reuse, but the licence text should be recorded in the source's approval note.
