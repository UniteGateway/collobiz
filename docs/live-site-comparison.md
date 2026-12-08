# www.collabiz.co vs this repository (branch `claude/collabiz-platform-build`)

## 29 Nov 2026 (evening): signed-in pages after the Smart Collab Finder

Re-crawled read-only with the live site's public Demo account. The live site has not changed since the morning
comparison: same 48 menu links, same dashboard and Collab start page.

| | Live site | This branch |
|---|---|---|
| Pages on live missing here | — | none (all 48 live menu pages open here) |
| `/collab` | Older start page (pathways, journey, what I have / need) | Smart Collab Finder (four steps, explained results, applications); the older page is at `/collab/have-need` |
| `/unite-solar` | Franchise plans | Unite Solar overview (8 ways to join, rate-card estimate, opportunities, dashboard); plans at `/unite-solar/franchise` |
| Only here | — | Unite Solar join, power, proposals, projects, investment and dashboard pages; COMEARN, Venture AI, POWERTRADE, Industry Club board, dealer, Unite Club; admin Collab programmes |
| Dashboard | Hero, 10 tiles, 4 figures incl. "My connections", featured opportunities, action plan | Same layout; 12 tiles; 5 figures from real records (no "My connections": no record behind it yet) |
| Header | Search, AI Assistant, apps grid, account | Same, plus a mega-menu bar |

## 29 Nov 2026: public pages
**Method:** read-only browser crawl (`scripts/e2e-mega.mjs`-style, nothing submitted, not signed in). Every link on both
home pages (63 paths) was opened on www.collabiz.co and on this branch (production build, demo database), recording
status, heading, image count, amount of text, header and footer.
Signed-in pages: see the section below (same day, approved by the owner).

### Summary
The live site runs an **older build of this codebase**: same page designs and the same demo data. Every public page
on the live site exists here. This branch has more pages, a redesigned header and footer, and more imagery. The one
area where the live site has more is the **home page**, which still carries the long version (13 sections) that was
deliberately shortened here on request ("Simplify site").

### Pages on this branch that are missing on the live site (404 there)
`/start` (choose your path), `/partner-with-unite` (dealer / channel partner programme), `/club`, `/club/terms`,
`/club/legal` (Unite Industry Club), `/join` (join as any industry), `/unite-club`, `/umeet`.

### Unite business pages
- 33 business pages match the live site (same heading and content), mostly with slightly more text here.
- **Empty on the live site, complete here:** Sunora Paints, UNIECO, Unite Carpets, Unite Cement, Unite Furniture,
  Unite Ply, Unite Steel.
- **Empty on both** (listed as Unite businesses but no product record yet): Green Wallet, Unite Digital Bank. These
  were removed from this branch's menu; they need content before they are linked again.

### Header, footer, inner pages
| | Live site | This branch |
|---|---|---|
| Header | 9 plain text links (About … Contact) | 5 full-width mega menus with photo/logo thumbnails (41 links); phone accordion |
| Signed-in navigation | Sidebar only | Sidebar plus a full-width mega-menu bar (7 menus, 42 links) |
| Footer | 3 columns, 13 links | Logo strip (12 Unite businesses), 4–5 columns, 35 links, social links set by admins, "Your account" column when signed in |
| Inner pages (About, How it works, Membership, Catalogue, Contact, Success stories, Opportunities, Store…) | Text pages, no images | Photo hero or photo band with breadcrumbs on every one |
| Catalogue | No images | 52 product images |

### Home page: live sections not on this branch
The live home has a **live counters strip** (verified partners, Unite Group companies, live business offers, MW of
renewable capacity listed, open pipeline value) and these sections: "One place to find business, work together and
get paid", "Three ways in", "What can we build together?", "From what you have to what you earn", "Everything your
business needs" (11 feature tiles), "Four ways business flows", "Built for the businesses that build India"
(6 industries), "Where partners are winning work", "Companies you can work with", "Bring your capability".
This branch keeps the shorter home: four paths (buy / sell / grow / earn), 45 Unite businesses, Unite brand products,
introduction-to-payment steps, platform guarantees and "Not sure where to start?".

### Defect found by the comparison and fixed here
- `/registry` is the internal developer screen list. It had been linked from the new menu as "Business registry";
  the link has been removed. It is still reachable by URL on the live site. On this branch it is now in the admin console (`/screens`, Unite administrators only) and `/registry` returns "page not found" (7 Dec 2026).

## 29 Nov 2026: signed-in pages
**Method:** signed in on both sites and opened every link in the menu (133 paths). Read-only: nothing was submitted
apart from the sign-in. The old demo partner (Asha Patil, Volt EPC) is **deactivated on the live site** ("This account
is not active"), so the live site was entered with its own public **Demo account** button (Sunrise Traders); this branch
used Asha Patil (Volt EPC). The sample companies and figures therefore differ.

| | Live (Demo Account · Sunrise Traders) | This branch (Asha Patil · Volt EPC) |
|---|---|---|
| Menu links | 48 | 129 (sidebar with expandable sub-pages + mega-menu bar) |
| Pages that open on both | 110 | 110 |
| Only here (404 on live) | — | 23: COMEARN (5), Venture AI (4), POWERTRADE (6), Industry Club board, products, power and agreements, Sell Unite products (`/dealer`), Unite Club (`/my-club`), BIZO, U meet |
| Only on live | — | none (live menu links to `/company/team`, `/leads/new`, `/ventures/roofz`, `/xchange`; all exist here) |

### Where the live site is ahead (design)
- **Signed-in layout:** slim icon-only sidebar, a search bar across the top ("Search for partners, projects, offers,
  businesses…"), an **AI Assistant** button, an apps-grid button and an account menu. This branch has the full
  text sidebar and the new mega-menu bar.
- **Dashboard:** "Turn Resources into Real Business." hero with **Post What I Have** / **Find What I Need**, ten
  module tiles (COLLAB, Business Offers, Launch, Franchise, Solar & Green Energy, Projects & Tenders, XCHANGE,
  Investments & JV, ROOFZ, More), four stat cards, a **My Action Plan – This Week** panel and **Featured
  Opportunities** as photo cards.
- **Collab start page:** three pathway cards (find a collaboration / explore business offers / start a business),
  a **collaboration journey** stepper with counts, and side-by-side **What I have / What I need** lists.
- Headings use sentence case ("Business offers"); this branch uses Title Case on older screens.
- Two routes are simplified on live: `/collab/workspace` → `/collab/requests`, `/energy/mine` → `/business-offers/mine`.

### Same on both
Opportunities, Energy marketplace, Earnings, ACTION OS, Tenders, Projects, Leads & CRM, Trading/XCHANGE, Unite Solar,
Franchise and the other shared pages use the same designs; differences are the demo data.

### Suggested next steps
1. Port the live dashboard, Collab start page and icon-rail layout (top search, AI Assistant, apps grid) into this
   branch — the live source is not on GitHub, so they would be rebuilt from the live screens.
2. Switch remaining Title Case headings to sentence case.
3. Reactivate the Asha Patil demo account on the live site (or document the Demo account) so tests and demos match.

## 18 Nov 2026: signed-in pages (previous comparison)
Signed in on the live site as the demo account Asha Patil (Volt EPC) and opened all 77 menu links. The 14 modules the
live site had and this branch lacked (Unite Green Park, Launch, Capacity, Micro-contracts, Demand pools, Commit,
Proof passport, Business QR, Invoices & P&L, Collab matches/requests/programmes, Home intent box and checklist,
landing "Three ways in") were rebuilt here and verified by tests. Everything added here since (COMEARN, Venture AI,
POWERTRADE, GO EB5, Industry Club, Unite Club, Powertek, Unite Solar franchise, signed-in mega menus) postdates the
live build.
