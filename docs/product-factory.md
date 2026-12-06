# Unite Product Factory (Phase 1)

New renewable-energy products from real demand. The Product Factory combines a **catalogue of base products** (conveyors,
water generators, cold rooms, pumps…) with **energy options** (solar, solar + battery, hybrid, wind–solar, Unite Powertek
controls) and **markets** (Indian states, UAE, Saudi Arabia, East Africa…). Every day it looks for demand evidence and
ranks the combinations. Unite staff decide which ideas members see; members join an idea as manufacturer, distributor,
dealer, installer, investor, sales agent or buyer. A shortlisted or published idea can be sent to Venture AI, where
partners, agreements and approvals continue.

```
Approved feed notices ┐                                     ┌→ Unite staff: shortlist / publish / reject
Open demand pools     ┼→ products × energy × markets → score ┼→ AI concept draft (Ollama) for the top ideas
Catalogue + markets   ┘        (evidence linked)             └→ Members: board, evidence, register interest → Venture AI
```

| Where | What |
|---|---|
| Web `/product-factory` | Published ideas with filters (market, energy, search), demand score and evidence count |
| Web `/product-factory/{code}` | Combination, score breakdown, solar sizing estimate, evidence with links, concept draft, register interest |
| Admin → Business → Product Factory | Scan now, recent scans, ideas (shortlist, publish, reject, draft concept, send to Venture AI), catalogue, markets, settings |
| API | `GET product-factory/ideas`, `GET product-factory/ideas/:id`, `POST product-factory/ideas/:id/interest`; staff: `GET admin/product-factory`, `POST/PATCH admin/product-factory/products`, `POST/PATCH admin/product-factory/markets`, `PUT admin/product-factory/settings`, `POST admin/product-factory/scan`, `POST admin/product-factory/ideas/:id/status|draft|venture` |

## How an idea is made
1. **Demand signals** — opportunity-feed items that Unite has approved (CPPP, SECI, PM Surya Ghar, World Bank, TED, ADB,
   last 180 days) and open member demand pools. Sample (demo) pools are never used.
2. **Evidence** — a signal counts for a product when it contains one of the product's keywords (whole words), and for a
   market when it names one of the market's keywords. A signal that names no catalogue market counts for every market in
   its country (so a Telangana notice is not counted for Gujarat, but an all-India notice is).
3. **Score (0–100)** — ranks demand signals; it is not a sales forecast. Matching items (up to 50), share from the last
   30 days (up to 20), member demand pools (up to 15), energy fit and sizing (up to 15). Without evidence the score is at
   most 15 and says so; by default such combinations are not kept (`minEvidence = 1`).
4. **Sizing (estimate)** — only when Unite has entered the product's load and hours a day (from a datasheet, with its
   source) and the market's peak sun hours (from a solar atlas, with its source). The API refuses a load or sun-hour
   figure without its source. Nothing is filled in by guesswork; the starter catalogue has no loads or sun hours.
5. **Concept draft** — written by the configured AI model (`AI_PROVIDER=ollama` uses your own Ollama server; Claude is
   also supported) for the top ideas after each scan (`autoDraftTop`, default 3) or on demand. The model gets the idea's
   record only and is told not to invent suppliers, prices, customers, certifications or numbers. The draft is labelled
   with the model that wrote it. Without a model, a labelled template is written instead.

## Rules
- Members see only **published** ideas; an idea needs at least one piece of evidence before it can be published.
- Members never see Unite's status notes or other businesses' names; staff see who registered interest.
- Sending to Venture AI creates a **draft** combination opportunity. Notices with a link and date become verified evidence;
  the rest are assumptions. Binding agreements, money and public claims still need human approval there.
- Every scan is logged (`pf_runs`); status changes, drafts, interest and hand-overs are written to the audit log.

## Settings (Admin → Product Factory → 5)
| Setting | Default | Meaning |
|---|---|---|
| Run the scan every day | on | Checked every 15 minutes; runs once per IST day after the time below |
| Daily time (IST) | 07:00 | After the 06:30 feed runs |
| AI concept drafts after each scan | 3 | Top new ideas without a draft; 0 = off |
| Minimum evidence items | 1 | 0 keeps every combination as "No evidence yet" (admin only) |

## Ollama on the Oracle free server
The pilot compose file already has an `ollama` service (profile `ai`, private network only). On a 12 GB Oracle Always Free
ARM server, COLLABIZ itself needs about 4 GB, so use the 7B model for both fast and deep work:
```
# infra/pilot/pilot.env
AI_PROVIDER=ollama
OLLAMA_URL=http://ollama:11434
OLLAMA_MODEL_FAST=qwen2.5:7b
OLLAMA_MODEL_DEEP=qwen2.5:7b

docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env --profile ai up -d
docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env exec ollama ollama pull qwen2.5:7b
```
On a CPU-only server a concept draft takes from tens of seconds to a few minutes; the daily scan drafts in the background.
See docs/ollama.md for sizing and model licences.

## Phase plan
1. **Phase 1 (this)** — catalogue, combinations, daily demand scan, scoring, Ollama concept drafts, ideas board, member interest, Venture AI hand-over.
2. Phase 2 — business strategy pack per idea, manufacturer invitations, virtual agreement through Industry Club.
3. Phase 3 — automatic microsite, distributor network, publicity drafts (approved before posting), member earnings.
4. Phase 4 — learning loop that re-ranks products by what actually sold.

## Tests
- `packages/types/src/product-factory.test.ts` — matching, market rules, scoring, sizing, combinations, starter catalogue (7)
- `apps/api/test/product-factory.e2e.ts` — staff/member access, source rules, scan with a stand-in Ollama server, re-scan, publish, interest, Venture AI hand-over, Ollama down, daily schedule (6)
- Browser suite "Product Factory · scan, publish, member board, evidence, interest" (desktop and mobile; synthetic notices on example.org)
