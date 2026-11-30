# Opportunity feed: public tenders and schemes, read daily

This is the source layer of the Business Intelligence Engine. See `business-intelligence-engine.md`.

Every morning after 06:30 IST, the API reads approved official sources. New items wait in a review queue, and members
see them only after a Unite administrator approves them. Each item always shows its source, the date it was found and
a link to the official page. They are public notices, not COLLABIZ offers.

## Sources (start set)
| Source | Page read | What it gives | Status from the build environment |
|---|---|---|---|
| **SECI** | `https://www.seci.co.in/tenders` | Every open SECI tender: ID, reference no., title, publication and bid-submission dates, details link | ✅ Read live on 29 Nov 2026: 16 tenders |
| **CPPP** | `https://eprocure.gov.in/cppp/latestactivetendersnew/cpppdata` | Latest active central tenders: title, reference / tender ID, published and closing dates, organisation | ⚠️ The site reset the connection from outside India. The reader is built to CPPP's published column layout but not yet checked against the live page. |
| **World Bank** (API) | `search.worldbank.org/api/v2/procnotices` | Open invitations (bids, EOI, prequalification) and works/goods contract awards worldwide, with the official contact | ✅ Read live on 29 Nov 2026: 134 usable of 200 |
| **TED (EU)** (API) | `api.ted.europa.eu/v3/notices/search` | Open EU contract notices for energy CPV codes, value when published | ✅ Read live on 29 Nov 2026: 95 |
| **PM Surya Ghar** | `https://pmsuryaghar.gov.in/` | The scheme (title, description, amounts on the page), plus a "page changed" item whenever the official page changes, so the subsidy figures in the solar rate card can be checked | ⚠️ The site answered 403 from outside India |

Government portals often accept only visitors from India. Run the API server in an Indian cloud region, for example
Mumbai or Hyderabad. On the first day, use **Run now** in Admin → Opportunity feed and check the result.

## How it works
- **Reading.** One request per source per day, identified as `COLLABIZ-OpportunityFeed/1.0`. robots.txt is honoured.
  Pages over 5 MB are refused.
- **Duplicates.** Each item is recognised again by its source and ID, so a rerun never creates a copy. If the source
  changes an item, the stored copy is updated.
- **Expiry.** Items past their closing date expire automatically.
- **Sorting** uses keyword rules you can read: sector (solar for PV, BESS, wind or hybrid), Finder goals (tender →
  "Find tenders / EPC work"), business types (EPC contractor; manufacturer or trader for supply tenders; consultant for
  PMC or survey work) and state (from state or major city names).
- **Review.** Admin → **Opportunity feed** lets you:
  - turn each source on or off (turning one back on records who approved it and that its terms allow reading);
  - set "Publish without review" (off by default);
  - use **Run now**;
  - approve or reject items one by one or in bulk;
  - see the run history.

  Unite administrators are notified when new items are waiting.
- **Where members see items:**
  - Projects & Tenders → "Public tenders from official portals";
  - Unite Solar → Projects → "Solar tenders from SECI and CPPP";
  - Smart Collab Finder → "From official sources", when the member's business types or goals fit.
- **API:**
  - `GET /public-notices?sector=&kind=&q=&goals=&types=`
  - `GET /public-notices/:id`
  - Admin: `GET /admin/web-feed`, `PATCH /admin/web-feed/sources/:code`, `POST /admin/web-feed/sources/:code/run`,
    `GET /admin/web-feed/items`, `POST /admin/web-feed/items/review`

## Adding sources later
Add a reader in `apps/api/src/modules/web-feed/parsers.ts`, then add the source to `SOURCES`. It needs an approval note
and must respect the site's terms. Good next candidates:
- MNRE notices;
- NTPC and NHPC tenders;
- state e-procurement portals (Telangana, Andhra Pradesh, Karnataka);
- GeM, through its official data access.

## Tests
- `apps/api/test/web-feed.e2e.ts`, using saved pages in `test/fixtures/web-feed/`.
  - The SECI sample is an excerpt of the real page.
  - The CPPP and PM Surya Ghar samples are constructed in their published format and labelled as such. Replace them
    with real saved pages once the server can reach those sites.
- Browser test: "Opportunity feed · admin approves a public tender, members see it on Tenders and in the Finder".
