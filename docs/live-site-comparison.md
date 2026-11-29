# www.collabiz.co vs this repository (branch `claude/collabiz-platform-build`)

## 29 Nov 2026: public pages
**Method:** read-only browser crawl (`scripts/e2e-mega.mjs`-style, nothing submitted, not signed in). Every link on both
home pages (63 paths) was opened on www.collabiz.co and on this branch (production build, demo database), recording
status, heading, image count, amount of text, header and footer.
**Not compared:** signed-in pages. Signing in to the live site with the demo account was not authorised in this
session; the 18 Nov comparison below covers them.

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
  the link has been removed. It is still reachable by URL on both sites and should be hidden in production.

## 18 Nov 2026: signed-in pages (previous comparison)
Signed in on the live site as the demo account Asha Patil (Volt EPC) and opened all 77 menu links. The 14 modules the
live site had and this branch lacked (Unite Green Park, Launch, Capacity, Micro-contracts, Demand pools, Commit,
Proof passport, Business QR, Invoices & P&L, Collab matches/requests/programmes, Home intent box and checklist,
landing "Three ways in") were rebuilt here and verified by tests. Everything added here since (COMEARN, Venture AI,
POWERTRADE, GO EB5, Industry Club, Unite Club, Powertek, Unite Solar franchise, signed-in mega menus) postdates the
live build.
