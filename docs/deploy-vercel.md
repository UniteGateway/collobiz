# Deploy COLLABIZ with Vercel

Vercel hosts the **website** (`apps/web`) and the **admin console** (`apps/admin`).

Vercel cannot run these parts, which run on one small Linux server instead:
- the **API**, which runs all the time with background jobs, live updates and file uploads;
- **PostgreSQL**;
- **Redis**.

The website talks to the API over HTTPS. The API's public address answers only requests that carry a secret shared
with your Vercel sites.

```
Browser ──► Vercel: website / admin ──(HTTPS + secret)──► your server: Caddy ─► API ─► PostgreSQL, Redis
```

## 1. API server (about 15 minutes)
1. **Rent a server and point a domain at it.** Use any Ubuntu server with 2–4 vCPU and 4–8 GB RAM. Create a DNS
   "A" record such as `api.collabiz.yourdomain.com` pointing at its IP address. Open ports 80 and 443.
2. **Copy the code and run the setup:**
   ```bash
   git clone https://github.com/UniteGateway/collobiz.git collabiz && cd collabiz
   sudo bash infra/pilot/setup.sh --api-only --api api.collabiz.yourdomain.com \
     --web app.collabiz.yourdomain.com --admin admin.collabiz.yourdomain.com \
     --email you@yourdomain.com --smtp 'smtps://USER:PASS@smtp.provider.com:465' [--demo]
   ```
   - `--web` and `--admin` are the domains your Vercel projects will use. They are needed for e-mail links and to allow
     requests from those sites.
   - `--demo` loads the sample database. Leave it out for a real, empty launch.
3. **Copy the two values the script prints at the end.** You need them in Vercel.
   - `API_INTERNAL_URL=https://api.collabiz.yourdomain.com`
   - `API_PROXY_SECRET=…` (a long random value, also saved in `infra/pilot/pilot.env`)

## 2. Vercel: the website
1. In Vercel, choose **Add New → Project** and import the GitHub repository `UniteGateway/collobiz`.
2. Set **Root Directory** to `apps/web`. The framework (Next.js) and the build settings come from `apps/web/vercel.json`.
3. Add these **Environment Variables** for Production:
   - `API_INTERNAL_URL` (from step 1)
   - `API_PROXY_SECRET` (from step 1)
   - optional: `NEXT_PUBLIC_WEB_URL=https://app.collabiz.yourdomain.com`
4. Click **Deploy**.
5. Under **Settings → Domains**, add `app.collabiz.yourdomain.com` and create the DNS record Vercel shows you.

## 3. Vercel: the admin console
Repeat section 2 as a second project, with these differences:
- Root Directory: `apps/admin`
- Domain: `admin.collabiz.yourdomain.com`
- The same two environment variables

To restrict who can open the admin console, you can turn on Vercel's **Deployment Protection** for this project.

## 4. First login
- **Demo database:** sign in with `asha@voltepc.example` / `Collabiz#2026`. Every demo account uses this password, so
  use it for demonstrations only.
- **Real launch:**
  1. On the server, run `docker compose -f infra/pilot/docker-compose.api.yml --env-file infra/pilot/pilot.env exec api node dist/db/bootstrap.js --platform-name "Unite Group Pvt Ltd"`.
  2. Register the owner on the website.
  3. Run the same command again with `--super-admin owner@yourdomain.com`.

## Updates
- **Website and admin.** Vercel redeploys on every push to `main`.
- **API.** On the server, run `git pull && sudo bash infra/pilot/setup.sh --api-only`. New database migrations run
  automatically.

## Checked
- **Vercel build:** both projects built successfully with Vercel's own build tool (`vercel build`, CLI 65.16.0) using
  the settings above.
- **End-to-end test with localhost domains:**
  - The API-only server came up healthy.
  - Requests without the secret were refused (403); requests with it got through.
  - A production website build connected over HTTPS with the secret.
  - Sign-in, the dashboard, Smart Collab Finder and Unite Solar loaded with no page errors.
- **Not yet done:** a run on a real Vercel account or a real public server.

## Good to know
- **Live updates** (chat and notifications) stream through Vercel functions, which have a time limit. The page
  reconnects automatically when a stream ends.
- **Uploaded files** stay on the server's disk (the `storage` volume). Back it up with the database
  (`docs/runbooks/backup-restore.md`).
- **WhatsApp webhook:** `https://app.collabiz.yourdomain.com/api/v1/public/whatsapp/webhook`. It reaches the API
  through the website.
