# Website content, guide chat and U meet

## Website content (Admin → Website content)
- **Social links**: Facebook, Instagram, YouTube, LinkedIn, X, WhatsApp, Telegram. Only `https` links on each network's own
  host are accepted. Links appear as large icons in the dark footer of every public page and as a strip at the bottom of every
  signed-in page. A network with no link is hidden — the site never shows placeholder links.
- **Large footer icons**: all seven networks appear as large brand-coloured icons. Networks without a link are dimmed
  with a "Soon" label and are **not** links. WhatsApp links to Unite's contact number (+91 96676 60773) until a WhatsApp
  link is set.
- **App store links** (Admin → Website content → App store links): "Get the COLLABIZ app" buttons for Google Play and
  the App Store. Each button reads "Coming soon" and is not a link until its store page is entered; only
  `https://play.google.com/…` and `https://apps.apple.com/…` are accepted. The buttons use plain phone icons, not the
  Apple or Google logos, which their badge rules allow only once an app is published.
- **Videos**: paste a YouTube link (watch, youtu.be, shorts, embed or live) and choose where it appears: the home page, any
  listed public page, any Unite product page (`product:<slug>`), or a members' module (`module:dashboard`, `module:umeet`).
  Pages show a thumbnail first; the player (youtube-nocookie.com) loads only when the visitor presses play. Hidden videos stay
  in the library. If a page has no video, the section does not appear.
- Videos are YouTube links, not file uploads: upload the video to Unite's YouTube channel first.
- API: `GET /public/site`, `GET /admin/site`, `PUT /admin/site/social`, `POST|PUT|DELETE /admin/site/videos[/:id]` (Unite
  admins and super admins; changes are audited).

## Inner page design
Public inner pages use `components/PageHero.tsx`: a large hero in one of three layouts (cover photo, split with framed photos,
colour band with a photo strip) and eight colour tones, so each module looks different; plus photo mosaics, image + text
features, photo cards and a closing photo call to action. Listing screens get their look from `components/PublicScreen.tsx`.

| Page | Layout · tone |
|---|---|
| About | cover · navy |
| How it works | split · ocean |
| Get started | cover · teal |
| Join | split · sunrise |
| Membership | band · plum |
| Industry Club | band · forest |
| Unite businesses | cover · graphite |
| Sell Unite products | split · earth |
| Store | split · sunrise |
| Contact | split · ocean |
| Group companies / Catalogue / Opportunities / Success stories / Locations | cover navy / split teal / band ocean / split sunrise / cover graphite |

## COLLABIZ guide chat
A "Need help?" button on every public and signed-in page. The guide is **rules-based** (not a language model): it answers
common questions (solar, dealerships, Unite products, joining, earning, U meet, prices, sign-in, tenders, GO EB5, contact)
with links to the right page. "Talk to a person" hands the chat to the Unite team — visitors give an email first; members are
known. Unite admins are notified and answer in **Admin → Guide chats**; the reply appears in the visitor's chat window (and as
a notification for members). While the team has the chat, the guide stays quiet.
The conversation is kept with a random token in the browser (only its hash is stored).

## U meet
- `/umeet`: start a meeting now (60 minutes, optional invitees — colleagues or members of verified businesses, as for
  scheduled meetings), see upcoming meetings, schedule one.
- The meeting room shows the video **inside the page** when the video provider is Jitsi (`MEETING_PROVIDER=jitsi`,
  `MEETING_JITSI_BASE_URL`), with a "Open in a new tab" fallback, plus a meeting chat for attendees only and the existing
  agenda, attendance and minutes.
- With `MEETING_PROVIDER=local` meetings, chat, attendance and minutes work without video.
- **Production (self-hosted video).** The public meet.jit.si may require a moderator to sign in, so it is not suitable
  for business use. The single-server setup includes Jitsi Meet (Apache-2.0, release `stable-11031`):
  ```
  sudo bash infra/pilot/setup.sh --meet meet.example.com            # first run, or add it on a later run
  ```
  - Point the domain's DNS at the server and open **UDP 10000** as well as 80/443. The server's public IP is detected,
    or pass `--meet-ip`.
  - setup.sh writes the Jitsi settings and secrets into `pilot.env`. It adds an HTTPS site for the domain
    (`infra/pilot/sites/meet.caddy`) and starts the `meet` profile.
  - The website is rebuilt with the meeting host in its security policy.
  - **Token sign-in:** Jitsi runs with `AUTH_TYPE=jwt` and no guests. For each meeting the API signs a token for that
    room only, valid until 30 minutes after the meeting ends; the organiser is the moderator. People who are not invited
    get no link, and a guessed room name does not open. See `MEETING_JITSI_APP_ID` / `MEETING_JITSI_APP_SECRET`
    (tests: `apps/api/test/umeet-jitsi.e2e.ts`).
  - Sizing: one 4 vCPU / 8 GB server handles small meetings alongside COLLABIZ. For many simultaneous calls, put Jitsi
    on its own server and point `MEETING_JITSI_BASE_URL` at it.
  - Checked here: the configuration (compose and Caddy validated) and the token format. Not checked here: a live call
    on a real server. Run one test call after setup.

## Open items for Unite
- **Official social links.** Unite's own websites (collabiz.co, unitesolar.in, unitepowertek.com) publish no official
  Facebook, Instagram, YouTube, LinkedIn, X or Telegram accounts (checked 30 Nov 2026), so none are filled in. The only
  public channel found is WhatsApp **+91 96676 60773**, used on unitepowertek.com and already shown in the COLLABIZ
  footer and contact page. Enter the accounts in **Admin → Website content → Social links**; the icons appear at once.
- **Videos.** No Unite YouTube videos were found on those sites. Upload them to Unite's YouTube channel, then paste the
  links in **Admin → Website content → Videos** and choose the pages.
- **U meet video in production.** Run `setup.sh --meet <domain>` (above) and make one test call.
