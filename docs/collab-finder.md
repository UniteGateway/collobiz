# Smart Collab Finder and the Unite Solar microsite

COLLAB is the single entry point to every business opportunity on COLLABIZ. A member says what they do, why they want
to collaborate and what they have. The Finder shows the programmes, tools and live offers that fit, explains why, and
takes them to a real application or module workflow.

## Where it lives

| Route | What it is |
|---|---|
| `/collab` | Smart Collab Finder (the previous Collab hub moved to `/collab/have-need`) |
| `/collab/applications/:id` | One application: status, what was shared, history, applicant actions; review panel for the programme manager |
| Admin → Business → **Collab programmes** (`/collab-programs`) | Programme management: edit, publish, open with a recorded approval, image upload, matching weights, capacity, applications, analytics |
| `/unite-solar` | Unite Solar overview: join cards, rate-card estimate, opportunities, dashboard, quick actions |
| `/unite-solar/join` | The 8 partner types, eligibility, terms and the application |
| `/unite-solar/power`, `/proposals`, `/projects`, `/invest`, `/workspace` | Get solar / power, proposals (quotes), projects, investment & JV, My Unite Solar |
| `/unite-solar/franchise` | Franchise plans (formerly `/unite-solar`); apply, my franchise, sales, inventory and earnings pages are unchanged |

## Page layout

The layout follows the approved mockup. On the left are four numbered sections:
1. What do you do? The 8 common business types are shown as cards; 15 more are under "More business types".
2. Why do you want to collaborate? There are 18 goals, and the ones relevant to the chosen business types come first.
3. What do you have? There are 19 resources. Optional detail fields open only for the chosen resources. Electricity
   details open only when an energy goal is chosen.
4. Tell us more (optional). This is free text and can be dictated with the browser's speech recognition.

On the right is a sticky panel with three tabs: Recommended for me, All collaboration options and My applications.

How the results behave:
- Results update as the member chooses. Requests are debounced, and a late answer never replaces a newer one.
- "Find my best collaborations" saves a new version of the selections and runs a saved, explained match.
- After a saved match, the member can save the search and get alerts.
- Unsent selections stay in the browser as a draft.
- On a phone the page is a single column, with a sticky "Find matches" bar and a jump to the results.

## Matching: two layers

1. **Eligibility.** This layer is deterministic and is defined in `packages/types/src/collab-finder.ts`. A programme is
   eligible only if:
   - it is published,
   - it is relevant to the member's business types, goals or resources,
   - it is available in their state,
   - at least one of its required resources is selected.

   It is actionable only if it is also open or invite-only and not full. Programmes for verified businesses only also
   need KYB.
2. **Ranking.** Fit points come from weights that admins can edit per programme: business type 30, goal 25,
   resource 20, location 10. Every point comes with its reason.
   - The free text is read into taxonomy codes. Keyword rules do this by default. When `AI_PROVIDER=anthropic` and a key
     are configured, an AI model also does it, and its output is validated against the code lists.
   - Codes read from the text add ranking points, marked "(read from your description)". They never satisfy a
     requirement, so an AI cannot make anyone eligible.
   - Fit is labelled Strong, Good or Possible, with the note that it is not a probability of a deal.
   - A matched programme that is not open suggests an open alternative.

Live Business Offers are included with the same visibility rules as Business Offers:
- open status only;
- Unite first-look windows respected;
- confidential publishers hidden;
- no contact details;
- regulated categories marked "Discovery only".

## Programme catalogue and statuses

There are 28 entries, seeded once into `collab_programs`. Admin edits are never overwritten.

**COLLABIZ tools.** These are open and their buttons open the module itself:
- XCHANGE
- Business offers
- Micro-contracts
- Capacity calendar
- Projects & tenders
- COLLABIZ ONE
- Launch
- COMEARN
- Demand pools
- Trade & exports
- Invest together
- POWERTRADE
- Group captive / open access
- Powertek

**Programmes reviewed by their company:**
- **Unite Solar sales agent, channel partner, EPC partner, supplier, technical consultant and corporate partner.**
  Open, because the owner asked for anyone to be able to join. Applications are reviewed, and terms are set only in the
  agreement.
- **Unite Solar investment & JV.** Invite only.
- **Unite Solar franchise.** Open, but it links to the existing franchise application, so there is no duplicate flow.
- **ROOFZ, PRIZO, BPO & outsourcing, ADBUZ, LeadDNA and Unite Developers.** These stay "Coming soon" until the company
  approves them, and members can ask to be notified. Opening one needs a recorded approval note and notifies the
  members watching it. The older `programmes/:code` opening also opens the Finder entry.

## Applications

Flow: Draft → Submitted → Under review → Documents required / Eligible / Ineligible → Commercial review → Approved →
Activated. A member can withdraw at any stage before activation.

- The member must consent to sharing their profile.
- The verified profile is reused: name, city, GSTIN, sectors and regions are snapshotted with the application. Only the
  programme's own questions are asked.
- Each request needs an `Idempotency-Key`.
- There is one live application per organisation and programme, enforced in both the API and a unique index in the
  database.
- An application gets a reference such as `CPA-2026-123456`.
- The programme manager is notified: the programme's assigned manager user or organisation, otherwise Unite
  administrators.
- Managers must add a note when asking for documents, starting commercial review, rejecting or ruling ineligible.
  Approval also needs a note of at least 10 characters recording who approved it.
- Nothing is approved automatically. After approval the agreement is prepared in Contracts.
- The application history in `collab_application_events` is append-only, enforced by a database trigger.

**ACTION OS connector `collab_applications`:**
- Applicants see documents to send, commercial terms to review, an agreement to sign and drafts to finish.
- Programme managers see applications to review.

**Saved-search alerts:**
- They run every 6 hours, or on demand with `POST /admin/collab/searches/sweep`.
- They report only programmes and offers the member has not already seen.

## API

`GET /collab/config/options` · `GET /collab/finder/profile` · `GET /collab/programs` · `GET /collab/programs/:code` ·
`GET /collab/programs/:code/image` · `POST /collab/programs/:code/notify` · `POST /collab/matches/preview` ·
`POST /collab/intents` · `PATCH /collab/intents/:id` · `POST /collab/matches/search` · `GET /collab/matches/:id` ·
`POST /collab/searches/save` · `GET /collab/searches` · `GET|POST /collab/applications` · `GET /collab/applications/:id` ·
`POST /collab/applications/:id/status` · `GET|POST /admin/collab/programs` · `PATCH /admin/collab/programs/:code` ·
`POST /admin/collab/programs/:code/image` · `GET /admin/collab/applications` · `POST /admin/collab/applications/:id/status` ·
`GET /admin/collab/analytics` · `POST /admin/collab/searches/sweep` · `GET /solar/estimate`

`/collab/profile` already existed for "What I have / need", so the Finder's prefill is served at `/collab/finder/profile`.

## Unite Solar figures

The mockups show sample figures such as savings, sales and commissions. The app shows the member's own records
instead:
- partner applications;
- quotations, won projects and commission on won orders, from the solar quotes they own (verified partners only);
- an indicative EPC value or PPA tariff, calculated from the rate card the admin already maintains in Admin → Solar.

Nothing is hard-coded or illustrative.

**Quote builder link.** "Create quote" opens the existing quote builder with the model, capacity and state filled in.

**Models not in the quote builder yet:**
- BOOT, open access, group captive and battery storage are not quote types yet.
- Get solar / power sends these requests to Green Park, to POWERTRADE, or to an application to become a corporate partner.

## Tests

- API: `apps/api/test/collab-finder.e2e.ts`.
  - Catalogue statuses.
  - Store, manufacturer, office, roof owner, contractor, consultant and trader journeys.
  - Multiple goals and resources.
  - Text that cannot bypass eligibility, and unverified gating.
  - Versioned intents, saved runs and tenant isolation.
  - Consent, missing answers, duplicates, and closed or module programmes.
  - Manager review with notes, notifications and ACTION OS.
  - Saved-search alerts, publish and unpublish, admin rights and analytics.
- Browser (`scripts/e2e-suites.mjs`): "Smart Collab Finder · …" and "Unite Solar · …" on desktop and phone. The older
  Collab tests now open `/collab/have-need`.
