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
- **Firewall:** ports 22, 80 and 443 open. Nothing else needs to be public.

## 2. Copy the code to the server
Either clone the repository with git:
```bash
git clone https://github.com/unitegateway/collobiz.git collabiz && cd collabiz && git checkout claude/collabiz-platform-build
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

## 4. Day to day
| Task | Command (from the `collabiz` folder) |
|---|---|
| See status | `docker compose -f infra/pilot/docker-compose.pilot.yml --env-file infra/pilot/pilot.env ps` |
| Logs | `… logs -f api` (or `web`, `admin`, `caddy`) |
| Update to a new version | `git pull && sudo bash infra/pilot/setup.sh` (new database migrations run automatically) |
| Restart | `… restart` |
| Back up | see `docs/runbooks/backup-restore.md` (database volume plus the `storage` volume for uploaded files) |

**Keep `FIELD_ENCRYPTION_KEY` from `pilot.env` in a password manager.** Without it, saved bank and PAN details cannot
be read again.

## 5. Not connected yet (works without them; add when ready)
- **Payments.** Records are kept, but no money moves through a gateway.
- **SMS and WhatsApp.**
- **E-sign provider.** Built-in signing works.
- **Cloud file storage.** Uploads are saved on the server's disk, in the `storage` volume.
- **The AI model.** The rules-based mode works without one. Set `AI_PROVIDER=anthropic` and a key to use the model.

## 6. Checked
`infra/pilot/setup.sh` was run end to end on a test machine with `localhost` domains and the demo database. Results:
- all six containers came up healthy;
- HTTPS served the website and the admin console;
- demo sign-in worked;
- the Smart Collab Finder and Unite Solar pages loaded with data.

The setup has not yet been run on a real public server or domain.
