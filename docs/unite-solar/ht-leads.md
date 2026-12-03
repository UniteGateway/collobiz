# Unite Solar · HT leads (confidential)

A protected workspace for the Unite Solar team, agents and consultants. It holds the DISCOM HT consumer list and turns it into work:
segments (open access, project leasing, rooftop EPC), approximate consumption and plant size, site visits, existing-solar checks,
a satellite view of the site and automatic proposals.

Web: **Unite Solar → HT leads** (`/unite-solar/ht`). Admin: **Business → HT leads (confidential)** (`/ht-leads`).

## Two locks
1. **Access grant.** A Unite administrator gives a named COLLABIZ account access as a viewer, agent or manager, for all circles
   or only some of them, with an optional end date. Removing access ends the person's open session at once.
2. **Module password.** Set by a Unite administrator (12+ characters, stored only as a scrypt hash). Anyone with a grant must
   enter it to open the data. The unlock lasts for the hours set in HT settings (4 by default) in that browser tab only.
   Five wrong tries in 15 minutes block that person for 15 minutes. Changing the password signs everyone out.

Administrators need the password too to import or delete data.

| Role | Can do |
|---|---|
| Viewer | Browse the list and records. No contacts, no changes |
| Agent | Visits, outcomes, proposals and locations. Phone and e-mail only for consumers assigned to them or with their visit |
| Manager | Everything in their circles; assigns leads and visits to others |

## Data protection
- Service number, name, address, phone and e-mail are encrypted in the database (AES-256-GCM, `FIELD_ENCRYPTION_KEY`).
  Searching by service number uses a keyed hash.
- Phone and e-mail are masked. **Show contact** asks for a reason, which goes into the log.
- Every unlock (and failed try), list, view, contact reveal, visit, proposal, setting change, import and deletion is written
  to `ht_access_log`. A database trigger stops anyone changing or deleting log rows.
- No export button. Lists are 50 rows a page.
- The satellite view uses only coordinates. Nothing about the consumer is sent to any map service.
- **Delete all HT data** (admin, with the password and a typed confirmation) removes consumers, visits and proposals. The log stays.
- The source file must never be committed to Git, attached to a chat or uploaded to any other service. It is not in the
  database export, the demo database or any zip.

## Segments (editable in HT settings)
In this order:
1. Contracted demand ≥ 1,000 kVA → **Open access** (third-party solar through the grid).
2. Government service (SERV_TYPE = G) → **Project leasing** (RESCO/OPEX, no capital budget).
3. About ≥ 50,000 kWh a month → **Project leasing**.
4. Everyone else → **Rooftop EPC**.

Consumers with 100 kVA or more are also flagged as eligible for green energy open access.

## Approximate consumption and plant size (estimates)
- `ENERGY_SALES` is read as **kWh per month**. Switch to "per year" in settings if the DISCOM confirms that.
- A year's use is twelve times the monthly figure. The plant is sized to cover a share of it: open access 50%, leasing 40%,
  rooftop 30%. Generation is 1,500 kWh/kWp a year for Telangana, from the Unite Solar configuration.
- A rooftop plant is capped at 80% of contracted demand.
- `DEMAND` is stored but not used, because its unit is not stated in the file.
- The comparison panel shows the roof the plant needs at about 10 m²/kWp, against the usable roof measured at the visit.

## Visits and existing solar
Schedule a visit for yourself (or, as a manager, for anyone with access). At the visit, record:
- whether there is existing solar (none, rooftop, ground-mounted or open-access) and its kW;
- usable roof area;
- interest.

On a completed visit, the device's GPS position becomes the site location if the agent allows it. A location can also be
pasted (coordinates or a Google Maps link).

## Satellite view
- Always: **Open satellite view** opens Google Maps in satellite mode at the site's coordinates.
- Optional: set `HT_SATELLITE_TILE_URL` (an `{z}/{x}/{y}` imagery tile service you are licensed to use) to show the imagery
  inside the page.

## Proposals
**Create proposal** uses the record and current settings.

| Segment | What it uses | What it shows |
|---|---|---|
| Rooftop EPC | Unite Solar EPC rate card (₹/Wp by size) + GST | Investment, year-1 and 25-year saving, simple payback |
| Project leasing | Energy charge less the leasing discount | Price per kWh, savings, no customer capital |
| Open access | Generator tariff + open-access charges | Landed cost per kWh, savings |

Savings stay blank until an administrator enters the energy charge for the category (and, for open access, the generator
tariff) from the current TGERC tariff order. The proposal page prints to PDF.

## Before using real data
- Confirm that Unite is authorised to use this DISCOM data for solar sales, and on what terms (Digital Personal Data
  Protection Act 2023; any agreement with the DISCOM). Contacting consumers must respect "do not call" choices (TRAI TCCCPR).
- Enter the HT tariffs, category names and open-access charges.
- Set the password and hand it over in person.

## Code
- Rules: `packages/types/src/ht-leads.ts` (`htSegment`, `htEstimate`, `htProposal`, `satelliteLink`, `parseLatLng`).
- API: `apps/api/src/modules/ht-leads/ht-leads.controller.ts`. Database: migration `0082_ht_leads` (append-only log trigger).
- Web: `apps/web/components/HtLeads.tsx`, `/unite-solar/ht`, `/unite-solar/ht/[id]`, `/unite-solar/ht/visits`,
  `/unite-solar/ht/proposals/[id]`. Admin: `apps/admin/app/(console)/ht-leads`.
- Tests: `apps/api/test/ht-leads.e2e.ts` (7) and the browser suite "Unite Solar HT leads". Both use invented test rows only.
