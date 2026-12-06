# Business deals

Business deals are business offers (franchises, dealerships, joint ventures, contracts, businesses for sale, idle
capacity and more) shown on the public home page with a live count. Visitors press **Connect** to send an
expression of interest.

## How deals get onto the list

| Source | Who | Goes live |
| --- | --- | --- |
| Posted by a member | A verified member business | After a moderator's checks (Admin → Business deals) |
| Added by the Unite team | A moderator enters it for a Unite Group company (Admin → Business deals → Add a deal) | At once (a person entered it) |
| Found by the AI agent | The deal agent drafts it from an approved public page (Admin → Deal agent) | Only after a moderator opens the source and ticks "Source page opened and the deal confirmed there" |

Every deal shows where it came from. A deal the agent found always keeps its source link.

## Connect (expression of interest)

- `POST /v1/business-offers/:id/interest` (signed in): what you bring, an optional message. One per business per deal. A reference `EOI-YYYY-NNNNNN` is returned.
- The deal owner (and, for deals the Unite team or the agent added, the Unite team) sees the interest on the deal page and accepts or declines: `POST /v1/business-offers/:id/interests/:interestId/accept|decline`.
- Contact details are shared both ways only after acceptance.
- Regulated categories (business sale, acquisition, urgent exit) stay discovery only: no Connect button.

## The deal agent

- Sources: government or public notice boards, and companies' "dealers / franchise partners wanted" pages. A moderator adds each page, says why it may be read, and chooses the Unite Group company that owns its deals and receives the interest. A new source is off until turned on.
- One run reads one page, after checking robots.txt, and names itself (`COLLABIZ-DealAgent/1.0`).
- It finds RSS/Atom entries, or links on an HTML page, whose words mark a deal ("franchise", "dealers wanted", "joint venture", "expression of interest" …), and files each under a deal type. Other news is skipped. Pages already drafted are skipped.
- With a language model configured (`common/llm`) it tidies the title and summary from the same words; it never adds facts. Without one, the rule draft is used.
- Runs are started by a moderator ("Run the agent now"). There is no automatic schedule yet.
- Before production: confirm each source's terms allow automated reading and reuse.

## Endpoints

- `GET /v1/public/business-deals?limit=6` (public): `total`, `byType`, newest live `items`. Deals in a Unite first-look window are hidden.
- `POST /v1/admin/business-deals` (moderators): manual entry.
- `GET/POST /v1/admin/deal-sources`, `PATCH /v1/admin/deal-sources/:id` (`enabled`), `POST /v1/admin/deal-sources/:id/run` (moderators).

Tests: `apps/api/test/business-deals.e2e.ts`; browser suite "Business deals".

## Business deals page and the deal dashboard

The "Business deals" button (home page hero and site header) opens `/deals`: every live deal, grouped by category, with a category list, search, and on each card the investment and payback (owner's figures) and the risk band. Each deal opens its dashboard at `/deals/:id`, which anyone can read without signing in:

| Part | What it shows | Where it comes from |
| --- | --- | --- |
| Return on investment | Investment, monthly revenue and costs, months to set up; a month-by-month chart of money still to recover and when it pays back; return over the period | The owner's (or the Unite team's) own figures, with the basis in their words. Marked "Checked by …" only when a Unite moderator checked them; changing the figures clears the check. Not shown for sales, acquisitions or investments |
| Risk meter | A score from 5 to 100 and a band (lower / medium / higher), with every factor that moved it | Worked out from the facts on the page only (`riskMeter` in `packages/types/src/deal-room.ts`): who the owner is, money asked up front, protections, payback, whether figures were checked, market sources, documents. A guide, not advice |
| Securities and protections | Deposit, bank guarantee, escrow, buy-back, collateral, insurance, exclusive territory, exit clause … | The owner |
| Market study | Market size, demand, competition, location, and the sources used | The owner or the Unite team |
| Documents vault | Presentations, pitch decks, agreements, brochures, financials, licences, other | Uploaded files (PDF, PNG, JPEG, WEBP, 15 MB). Titles are shown to everyone; each file opens for **Anyone**, **Signed-in businesses**, or **After your interest is accepted**. Agreements are never open to everyone. Each opening is audited |
| Pictures and videos | Uploaded pictures; YouTube or Vimeo videos, loaded only when the viewer presses play | The owner |
| Expert advice | A business asks for an online session (topic + up to three times); the Unite team books it (Admin → Expert sessions) and a U meet room is created for both | |
| Connect | Expression of interest (as above) | |

The deal owner's admins and Unite moderators fill the dashboard at `/deals/:id/edit` (also linked from the in-app deal page and Admin → Business deals).

Endpoints: `GET /v1/public/deals?category&q`, `GET /v1/public/deals/:id`, `GET /v1/public/deals/:id/files/:fileId/url` (public, personalised when signed in); `PUT /v1/deals/:id/dashboard`, `POST /v1/deals/:id/dashboard/roi-check`, `POST/DELETE /v1/deals/:id/files[/:fileId]`; `POST /v1/deals/:id/expert`; `GET /v1/admin/expert-sessions`, `POST /v1/admin/expert-sessions/:id/schedule|close`. Migration 0087. Tests: `apps/api/test/deal-room.e2e.ts`; browser suite "Deal dashboard".
