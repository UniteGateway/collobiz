# Put COLLABIZ online on one server

Everything runs on one Linux server: the website, the admin console, the API, PostgreSQL, Redis and HTTPS
(Caddy, with free automatic Let's Encrypt certificates). Files: `infra/pilot/`.

## 1. What you need
- **A server.** Any provider works (DigitalOcean, Hetzner, AWS Lightsail, Azure, Google Cloud, E2E Networks, Hostinger VPS).
  Use Ubuntu 22.04 or 24.04 with 4 vCPU, 8 GB RAM and 80 GB SSD. 2 vCPU / 4 GB works for a small demo, but builds are slower.
- **Two domain names pointing at the server's IP address (DNS "A" records):**
  - `collabiz.yourdomain.com` for members;
  - `admin.collabiz.yourdomain.com` for the admin console.

  To replace the current www.collabiz.co, point `www.collabiz.co` and an admin name at the new server instead.
  Do this only when you are ready to switch over.
- **An SMTP e-mail account** for sign-in codes and invitations (for example Amazon SES, Zoho, SendGrid, Brevo or Google
  Workspace).
- **Firewall:** ports 22, 80 and 443 open. Nothing else needs to be public. `--firewall` (below) sets this up for you.
- **A server at your office or home works too.** If it has no public IP address, or your internet provider blocks
  ports 80 and 443, use `--tunnel` (section 3b). Nothing then needs to be opened in your router.

### Check the server first
On the server, inside the `collabiz` folder from step 2:
```bash
bash infra/pilot/check-server.sh --web collabiz.yourdomain.com --admin admin.collabiz.yourdomain.com
```
It only reads: it checks the system, CPU, memory, free disk, chip, ports 80 and 443, internet access, the public IP
address, whether the server is behind a router, and whether both domains already point at it. It ends with **READY**,
**READY WITH WARNINGS** or **NOT READY**, and prints no secrets, so its output is safe to share.

## 2. Copy the code to the server
Either clone the repository with git:
```bash
git clone https://github.com/unitegateway/collobiz.git collabiz && cd collabiz
```
or upload the release zip and unpack it:
```bash
scp collabiz-with-database-*.zip root@SERVER:/root/ && ssh root@SERVER
unzip collabiz-with-database-*.zip && cd collabiz
```

## 3. Run the setup (one command)
**Demo copy**, with the sample companies and demo logins (password `Collabiz#2026`):
```bash
sudo bash infra/pilot/setup.sh --web collabiz.yourdomain.com --admin admin.collabiz.yourdomain.com \
  --email it@yourdomain.com --smtp 'smtps://USER:PASSWORD@smtp.yourprovider.com:465' --demo
```
**Real launch** (empty database): run the same command without `--demo`. Then, as the script prints at the end:
1. run `bootstrap.js --platform-name`;
2. register the owner on the website;
3. run `bootstrap.js --super-admin owner@…`.

The script:
- installs Docker;
- writes `infra/pilot/pilot.env` with new random secrets (it is never committed);
- loads the demo database if you asked for it;
- builds and starts everything.

The first build takes 5–15 minutes. Then open `https://collabiz.yourdomain.com`.

To keep the admin console off the open internet, pass `--admin-ips "OFFICE_IP/32"` (space-separated ranges), or edit
`ADMIN_ALLOW_IPS` in `pilot.env`.

More options for the same command:
| Option | What it does |
|---|---|
| `--firewall` | Turns on the Ubuntu firewall (ufw) and allows only SSH (on whatever port your SSH uses), 80 and 443, plus UDP 10000 if you use U meet video. |
| `--tunnel` | Reaches the server through a Cloudflare Tunnel instead of open ports (section 3b). |
| `--no-backups` | Skips the daily backup. By default setup installs one (section 4b). |
| `--meet meet.yourdomain.com` | Self-hosted U meet video. Needs a public IP and UDP port 10000, so not with `--tunnel`. |

## 3b. Server at your office or home (Cloudflare Tunnel)
Use this when the server has no public IP address, sits behind a router you cannot forward ports on, or your
internet provider blocks ports 80 and 443. The server makes an outgoing connection to Cloudflare, and visitors reach it
through Cloudflare. Cloudflare's free plan is enough.

1. Create a free Cloudflare account and add your domain to it. Cloudflare shows two nameservers: set them at the
   company you bought the domain from. This moves the domain's DNS to Cloudflare. If the domain already runs a website
   or e-mail, Cloudflare copies the existing records; check they are all there before switching.
2. In Cloudflare, open **Zero Trust → Networks → Tunnels → Create a tunnel**, choose **Cloudflared**, and name it
   `collabiz`. On the "Install connector" page, copy only the long token after `--token`. **Do not** run the install
   command it shows: COLLABIZ runs the connector itself, in Docker.
3. Run setup with `--tunnel` added. It asks for the token once, without showing it, and keeps it in `pilot.env` on
   the server. Never paste the token into chat or e-mail.
   ```bash
   sudo bash infra/pilot/setup.sh --web collabiz.yourdomain.com --admin admin.collabiz.yourdomain.com \
     --email it@yourdomain.com --smtp 'smtps://USER:PASSWORD@smtp.yourprovider.com:465' --tunnel --firewall
   ```
4. Back in the tunnel, open **Public Hostname** and add two entries, both with service type **HTTP** and URL
   **`caddy:80`**: one for `collabiz.yourdomain.com` and one for `admin.collabiz.yourdomain.com`. Cloudflare creates
   the DNS records and the HTTPS certificates.

Notes:
- With the tunnel, ports 80 and 443 stay closed on the server (they are bound to the server itself only), and
  `--firewall` does not open them.
- `--admin-ips` still works: it checks the visitor's real address, which Cloudflare passes on. For a sign-in screen in
  front of the admin console as well, add a Cloudflare Access application for the admin domain (free for up to 50 people).
- Cloudflare decrypts the traffic as it passes through. If your data agreements require that no third party handles
  member traffic, use a server with a public IP instead.
- U meet video cannot run through a tunnel; it needs a server with a public IP.

## 4. Day to day
| Task | Command (from the `collabiz` folder) |
|---|---|
| See status | `docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env ps` |
| Logs | `… logs -f api` (or `web`, `admin`, `caddy`) |
| Update to a new version | `git pull && sudo bash infra/pilot/setup.sh` (new database migrations run automatically) |
| Restart | `… restart` |
| Check the server | `bash infra/pilot/check-server.sh` |
| Back up now | `sudo bash infra/pilot/backup.sh --verify` |

## 4b. Backups
Setup installs a daily backup at 03:00 server time (`/etc/cron.d/collabiz-backup`). Each run:
- saves the database, uploaded files, a row count for every table and checksums to
  `/var/backups/collabiz/collabiz-<time>/` (readable by root only);
- restores that copy into a temporary database next to the live one, checks every table's row count matches, then
  deletes the temporary database (the result is in `VERIFY.txt`; the live database is not touched);
- deletes this script's own backups older than 14 days.

The log is `/var/log/collabiz-backup.log`. A backup kept only on the same server is lost with the server, so **copy
`/var/backups/collabiz` to another machine or to encrypted cloud storage** as well. To restore, follow
`docs/runbooks/backup-restore.md` with `infra/backup/restore.sh`, which reads the same folder layout.

**Keep `FIELD_ENCRYPTION_KEY` from `pilot.env` in a password manager.** Without it, saved bank and PAN details cannot
be read again.

## 5. Not connected yet (works without them; add when ready)
- **Payments.** Records are kept, but no money moves through a gateway.
- **SMS and WhatsApp.**
- **E-sign provider.** Built-in signing works.
- **Cloud file storage.** Uploads are saved on the server's disk, in the `storage` volume.
- **The AI model.** The rules-based mode works without one. Set `AI_PROVIDER=anthropic` and a key to use the model.

## 6. Checked
`infra/pilot/setup.sh` was run end to end on a test machine (Ubuntu 24.04, Docker 29) with `localhost` domains and the
demo database, on 6 December 2026 (after the Clear app release). Results:
- all six containers came up; the API reported healthy;
- the demo database (82 migrations) was upgraded automatically to the current 85;
- the demo data was re-encrypted with the server's own key (24 values). Before this fix, demo **administrators could not
  sign in** on a new server: their authenticator secrets were encrypted with the public development key;
- HTTPS served the website, All features and the admin console; a member signed in and saved a role; a super admin
  signed in with password and authenticator code; no page errors;
- running setup again changed nothing (data not reloaded, nothing re-encrypted twice);
- `backup.sh --verify` backed up 324 tables and restored them into a temporary database with identical row counts;
- `--tunnel`: Caddy was reachable only on the server itself (port 80 closed to the network), routed both domains,
  and the admin console accepted the allowed visitor address and refused others. The connection to Cloudflare itself
  was not tested (it needs a real Cloudflare account and token).

Not tested: `--firewall` (the test machine cannot run a firewall), a real public server, real domains and Let's Encrypt
certificates, and a real Cloudflare Tunnel.
