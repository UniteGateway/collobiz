# WhatsApp Collab, Trust Score and Bill to proposal

## Trust Score (`/trust`)
- **The score.** Every business gets one score from 0 to 100, built only from records on COLLABIZ. The rules are in
  `packages/types/src/trust-score.ts`:

  | Part | Max points | Based on |
  |---|---|---|
  | Verified identity | 20 | KYB, GSTIN, how complete the profile is |
  | Delivery record | 25 | Milestones, projects, XCHANGE and micro-contract deliveries confirmed by clients, and how many were on time |
  | Payment record | 20 | Supplier invoices paid on time; micro-contract payments confirmed by the worker |
  | Signed agreements | 10 | Contracts and commitments signed by every party |
  | Reviews | 15 | Partner reviews and COMEARN ratings |
  | Time on COLLABIZ | 10 | How long the business has been on COLLABIZ |
  | Disputes | up to −30 | −10 upheld, −5 partly upheld, −2 open |

- **Band.** The score maps to a band: Highly trusted (80+), Trusted (60+), Building trust (40+) or New on COLLABIZ.
  Confidence shows Limited, Medium or Strong depending on how many records sit behind it.
- **Small samples.** With few records, every part except identity and time on COLLABIZ scales down, so one good job
  cannot produce a top score.
- **Who sees what.**
  - The business sees the full breakdown, tips to raise each part, and its history (one stored score per day).
  - Others see the score, the band and the points per part, but not the evidence.
  - Only verified businesses are shown to others.
- **Where it appears.**
  - Live offers in the Smart Collab Finder. It is hidden for confidential publishers.
  - The programme manager's application list in admin.
  - WhatsApp (menu option 3).
  - The account menu.
- **Wording.** It is not a credit rating or a guarantee, and the page says so.
- **API:** `GET /trust/me`, `GET /trust/orgs/:id`, `GET /trust/badges?ids=…`.

## WhatsApp Collab (`/profile/whatsapp`)
- **Linking.** The member creates a one-time code, valid for 30 minutes, in COLLABIZ. They then send `LINK 123456`
  from their WhatsApp to the business number. Sending from the number proves it is theirs.
- **Conversation.**
  1. Menu.
  2. Find collaborations: what you do, why, what you have, and a sentence about the business.
  3. Explained results.
  4. Then the member can:
     - `DETAILS n` to see an option in full;
     - `APPLY n`, which asks only the programme's questions, then asks for consent (`YES`) and submits;
     - `NOTIFY n` to be told when a programme opens.

  The menu also offers My applications, My trust score and Help. `STOP` stops all messages and `START` turns them back on.
- **Same rules as the web.** Every step calls the same Finder code as the website: eligibility, ranking, duplicate
  checks, verification and consent. The member acts in their linked business and never with administrator rights.
- **Webhook.** It accepts messages only with a valid `X-Hub-Signature-256` (`WHATSAPP_APP_SECRET`) and ignores
  repeated messages. Verification uses `WHATSAPP_VERIFY_TOKEN`.
- **Sending.**
  - Replies are normal messages inside WhatsApp's 24-hour window, which opens when the member messages first.
  - Messages that start a conversation, such as alerts and status updates, need Meta-approved templates. Those are not
    built yet.
- **Without credentials.** Until `WHATSAPP_TOKEN` and `WHATSAPP_PHONE_NUMBER_ID` are set, replies are logged as "not
  connected". Nothing is claimed as delivered.
- **"Try it here"** runs the same conversation in the browser without sending anything.
- **To go live:**
  1. Create a Meta WhatsApp Business account and register the number.
  2. Set the five `WHATSAPP_*` settings.
  3. Point the webhook to `https://<web-domain>/api/v1/public/whatsapp/webhook`, subscribed to "messages".

## Bill to proposal (`/solar/proposal`)
1. **Photograph or upload the bill.**
   - PDF bills are read directly.
   - Photos and scanned PDFs are read by the AI model, only when `AI_PROVIDER=anthropic` and a key are set. The result is
     checked against the expected fields and marked "read by AI".
   - Without the AI reader, the partner types the two numbers.
2. **Check the numbers:** units, amount, customer type, state, and optionally load and roof area.
3. **Compare** (`POST /solar/compare`): kit, rooftop EPC and PPA side by side, from the current Unite Solar rate card.
   - For each: system size, price, subsidy, net cost, year-one savings, payback, lifetime savings and CO₂ avoided.
   - Options that don't fit say why, for example PPA's minimum size.
   - One option is marked as suggested: PPA when it applies (no upfront cost), otherwise the shortest payback.
4. **Customer details and consent** create the proposal through the existing quote flow. It opens as a draft that can
   be printed or saved as PDF and marked as sent.

## Tests
- API: `apps/api/test/trust-whatsapp-bill.e2e.ts`. Covers:
  - Trust Score: parts adding up, visibility rules, badges;
  - webhook: verification and signature;
  - WhatsApp: linking, the full find-and-apply flow, refusal of duplicates, STOP, preview mode;
  - compare: all three options, PPA minimum size, partners only.
- Browser: the "Trust Score, WhatsApp Collab and Bill to proposal" suite, on desktop and phone.
