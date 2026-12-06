#!/usr/bin/env bash
# COLLABIZ — single-server setup (Ubuntu/Debian VPS with a public IP; 4 vCPU / 8 GB RAM / 80 GB SSD recommended).
#
#   git clone <repo> collabiz && cd collabiz           # or unzip the release and cd into it
#   sudo bash infra/pilot/setup.sh --web collabiz.example.com --admin admin.collabiz.example.com --email it@example.com [--demo]
#
# What it does (safe to run again):
#   1. installs Docker if missing
#   2. writes infra/pilot/pilot.env with freshly generated secrets (kept if it already exists; chmod 600)
#   3. starts PostgreSQL and Redis
#   4. --demo: loads database/collabiz-database.sql into an EMPTY database (sample companies, demo logins)
#      otherwise: empty database; the API creates the tables, then run the production bootstrap printed at the end
#   5. builds and starts API, web, admin and Caddy (automatic HTTPS from Let's Encrypt)
# Before running: point DNS A records for both domains at this server and open ports 80 and 443.
# --skip-build uses images already built on this machine (tags collabiz-pilot-api, -web, -admin).
# --api-only --api api.example.com: website and admin run on Vercel (docs/deploy-vercel.md); this server runs only
#   PostgreSQL, Redis, the API and HTTPS for api.example.com. --web/--admin are then the Vercel domains.
# --meet meet.example.com [--meet-ip <public IP>]: self-hosted U meet video (Jitsi) with token sign-in, so only invited
#   COLLABIZ attendees can join. Point the domain's DNS here and open UDP port 10000 as well. Can be added on a later run.
# E-mail (sign-in codes, invitations) needs an SMTP account: pass --smtp 'smtps://user:pass@host:465' or edit pilot.env.
# --tunnel: for a server at an office or home with no public IP or open ports. Traffic arrives through a Cloudflare
#   Tunnel (free Cloudflare account; your domain's DNS on Cloudflare). Asks once for the tunnel token on this server and
#   keeps it in pilot.env. Ports 80/443 stay closed to the internet. See docs/deploy-single-server.md.
# --firewall: turns on the Ubuntu firewall (ufw) allowing only SSH, 80 and 443 (and UDP 10000 for U meet).
# Daily backups: installs /etc/cron.d/collabiz-backup (03:00 server time, verified, 14 days kept in /var/backups/collabiz).
#   --no-backups skips it. Check the server first with: bash infra/pilot/check-server.sh --web ... --admin ...
set -euo pipefail
cd "$(dirname "$0")"
MEET=""; MEETIP=""; WEB=""; ADMIN=""; EMAIL=""; DEMO=0; TUNNEL=0; FIREWALL=0; BACKUPS=1; APIONLY=0; API=""; BUILD="--build"; SMTP=""; FROM=""; ALLOW="0.0.0.0/0 ::/0"
while [ $# -gt 0 ]; do case "$1" in
  --web) WEB="$2"; shift 2;; --admin) ADMIN="$2"; shift 2;; --email) EMAIL="$2"; shift 2;;
  --smtp) SMTP="$2"; shift 2;; --mail-from) FROM="$2"; shift 2;; --admin-ips) ALLOW="$2"; shift 2;;
  --meet) MEET="$2"; shift 2;; --meet-ip) MEETIP="$2"; shift 2;;
  --demo) DEMO=1; shift;; --tunnel) TUNNEL=1; shift;; --firewall) FIREWALL=1; shift;; --no-backups) BACKUPS=0; shift;; --api-only) APIONLY=1; shift;; --api) API="$2"; shift 2;; --skip-build) BUILD="--no-build"; shift;; *) echo "Unknown option $1"; exit 2;; esac; done
FILE=docker-compose.pilot.yml; [ "$APIONLY" = 1 ] && FILE=docker-compose.api.yml
COMPOSE="docker compose -f $FILE --env-file pilot.env"
say() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

if ! command -v docker >/dev/null 2>&1; then
  say "Installing Docker"
  curl -fsSL https://get.docker.com | sh
fi
docker compose version >/dev/null

if [ ! -f pilot.env ]; then
  [ -n "$WEB" ] && [ -n "$ADMIN" ] && [ -n "$EMAIL" ] || { echo "First run needs --web, --admin and --email"; exit 2; }
  [ "$APIONLY" = 0 ] || [ -n "$API" ] || { echo "--api-only needs --api <api domain>"; exit 2; }
  say "Writing pilot.env with new secrets"
  r() { openssl rand -hex "${1:-32}"; }
  DOMAIN="${WEB#*.}"
  sed -e "s|^WEB_DOMAIN=.*|WEB_DOMAIN=$WEB|" -e "s|^ADMIN_DOMAIN=.*|ADMIN_DOMAIN=$ADMIN|" -e "s|^ACME_EMAIL=.*|ACME_EMAIL=$EMAIL|" \
      -e "s|^ADMIN_ALLOW_IPS=.*|ADMIN_ALLOW_IPS=$ALLOW|" -e "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(r 24)|" \
      -e "s|^JWT_ACCESS_SECRET=.*|JWT_ACCESS_SECRET=$(r)|" -e "s|^JWT_REFRESH_SECRET=.*|JWT_REFRESH_SECRET=$(r)|" \
      -e "s|^DOWNLOAD_URL_SECRET=.*|DOWNLOAD_URL_SECRET=$(r)|" -e "s|^FIELD_ENCRYPTION_KEY=.*|FIELD_ENCRYPTION_KEY=$(r)|" \
      -e "s|^SMTP_URL=.*|SMTP_URL=${SMTP:-smtps://CHANGE_ME:CHANGE_ME@smtp.example.com:465}|" \
      -e "s|^MAIL_FROM=.*|MAIL_FROM=${FROM:-COLLABIZ <no-reply@$DOMAIN>}|" \
      -e "s|^DEMO_MODE=.*|DEMO_MODE=$([ $DEMO = 1 ] && echo true || echo false)|" pilot.env.example > pilot.env
  if [ "$APIONLY" = 1 ]; then printf 'API_DOMAIN=%s\nAPI_PROXY_SECRET=%s\n' "$API" "$(r)" >> pilot.env; fi
  chmod 600 pilot.env
  echo "Saved infra/pilot/pilot.env — back up FIELD_ENCRYPTION_KEY somewhere safe, away from database backups."
fi
# Self-hosted U meet video: add the settings once (secrets generated here), and the HTTPS site for the meet domain.
if [ -n "$MEET" ] && ! grep -q '^MEET_DOMAIN=' pilot.env; then
  [ "$APIONLY" = 0 ] || { echo "--meet runs on the full single-server setup (not --api-only)"; exit 2; }
  [ -n "$MEETIP" ] || MEETIP=$(curl -fsS --max-time 10 https://api.ipify.org || true)
  [ -n "$MEETIP" ] || { echo "Could not detect this server's public IP — pass --meet-ip <ip>"; exit 2; }
  say "Adding self-hosted U meet video at https://$MEET"
  r() { openssl rand -hex "${1:-32}"; }
  sed -i "s|^MEETING_PROVIDER=.*|MEETING_PROVIDER=jitsi|" pilot.env
  printf 'MEET_DOMAIN=%s\nMEET_PUBLIC_IP=%s\nMEETING_JITSI_BASE_URL=https://%s\nMEETING_JITSI_APP_ID=collabiz\nMEETING_JITSI_APP_SECRET=%s\nJICOFO_AUTH_PASSWORD=%s\nJVB_AUTH_PASSWORD=%s\n' \
    "$MEET" "$MEETIP" "$MEET" "$(r)" "$(r 16)" "$(r 16)" >> pilot.env
fi
if grep -q '^MEET_DOMAIN=' pilot.env; then
  MEET_DOMAIN=$(grep '^MEET_DOMAIN=' pilot.env | cut -d= -f2-)
  mkdir -p sites
  printf '%s {\n\timport security_headers\n\treverse_proxy jitsi-web:80\n}\n' "$MEET_DOMAIN" > sites/meet.caddy
  COMPOSE="$COMPOSE --profile meet"
fi
# Cloudflare Tunnel: Caddy serves plain HTTP on this machine only; cloudflared carries the traffic out to Cloudflare.
if [ "$TUNNEL" = 1 ] && ! grep -q '^TUNNEL_TOKEN=.' pilot.env; then
  [ "$APIONLY" = 0 ] || { echo "--tunnel runs on the full single-server setup (not --api-only)"; exit 2; }
  if [ -z "${TUNNEL_TOKEN:-}" ]; then
    [ -t 0 ] || { echo "--tunnel needs the tunnel token: run setup.sh in a terminal, or set TUNNEL_TOKEN in the environment"; exit 2; }
    echo "Paste the Cloudflare tunnel token (Cloudflare dashboard → Zero Trust → Networks → Tunnels → your tunnel →"
    read -rsp "Install connector → the long value after --token). It is not shown and stays on this server: " TUNNEL_TOKEN; echo
  fi
  [ ${#TUNNEL_TOKEN} -gt 40 ] || { echo "That does not look like a tunnel token"; exit 2; }
  sed -i '/^TUNNEL_TOKEN=/d; /^CADDYFILE=/d; /^CADDY_HTTP=/d; /^CADDY_HTTPS=/d' pilot.env
  printf 'TUNNEL_TOKEN=%s\nCADDYFILE=./Caddyfile.tunnel\nCADDY_HTTP=127.0.0.1:8080\nCADDY_HTTPS=127.0.0.1:8443\n' "$TUNNEL_TOKEN" >> pilot.env
  unset TUNNEL_TOKEN
fi
if grep -q '^TUNNEL_TOKEN=.' pilot.env; then
  grep -q '^MEET_DOMAIN=' pilot.env && { echo "U meet video needs a public UDP port, which a Cloudflare Tunnel cannot carry. Use a server with a public IP for --meet."; exit 2; }
  COMPOSE="$COMPOSE --profile tunnel"; TUNNEL=1
fi
grep -q 'CHANGE_ME' pilot.env && echo "NOTE: set SMTP_URL in infra/pilot/pilot.env so sign-in codes and invitations can be e-mailed."

say "Starting PostgreSQL and Redis"
$COMPOSE up -d postgres redis
until $COMPOSE exec -T postgres pg_isready -U collabiz_app -d collabiz >/dev/null 2>&1; do sleep 2; done

TABLES=$($COMPOSE exec -T postgres psql -U collabiz_app -d collabiz -Atc "select count(*) from pg_tables where schemaname='public'")
if [ "$DEMO" = 1 ]; then
  if [ "$TABLES" = "0" ]; then
    say "Loading the demo database (sample data, demo password Collabiz#2026)"
    $COMPOSE exec -T postgres psql -v ON_ERROR_STOP=1 -q -U collabiz_app -d collabiz < ../../database/collabiz-database.sql
  else
    echo "Database already has $TABLES tables — demo data not loaded again."
  fi
fi

say "Building and starting $([ "$APIONLY" = 1 ] && echo 'the API' || echo 'API, web, admin') and HTTPS (first build takes 5–15 minutes)"
$COMPOSE up -d $BUILD
for i in $(seq 1 90); do
  [ "$($COMPOSE ps --format '{{.Health}}' api 2>/dev/null)" = "healthy" ] && break; sleep 5
done
$COMPOSE ps
# The demo data ships encrypted with the public development key; switch it to this server's own key (safe to repeat).
if [ "$DEMO" = 1 ]; then
  say "Re-encrypting the demo data with this server's key"
  $COMPOSE exec -T api node dist/db/reencrypt-demo.js
fi

WEB_DOMAIN=$(grep "^WEB_DOMAIN=" pilot.env | cut -d= -f2-); ADMIN_DOMAIN=$(grep "^ADMIN_DOMAIN=" pilot.env | cut -d= -f2-)
if [ "$FIREWALL" = 1 ]; then
  say "Turning on the firewall (ufw)"
  command -v ufw >/dev/null 2>&1 || { apt-get update -qq && apt-get install -y -qq ufw; }
  SSH_PORTS=$(sshd -T 2>/dev/null | awk '$1 == "port" {print $2}' | sort -u); SSH_PORTS=${SSH_PORTS:-22}
  for p in $SSH_PORTS; do ufw allow "$p/tcp" comment 'SSH' >/dev/null; done
  [ "$TUNNEL" = 1 ] || { ufw allow 80/tcp comment 'COLLABIZ HTTP' >/dev/null; ufw allow 443/tcp comment 'COLLABIZ HTTPS' >/dev/null; }
  grep -q '^MEET_DOMAIN=' pilot.env && ufw allow 10000/udp comment 'U meet video' >/dev/null
  ufw --force enable >/dev/null && ufw status | sed 's/^/  /'
fi
if [ "$BACKUPS" = 1 ] && [ -d /etc/cron.d ] && [ "$(id -u)" = 0 ]; then
  REPO=$(cd ../.. && pwd)
  printf '# COLLABIZ daily backup, written by infra/pilot/setup.sh (run setup.sh with --no-backups and delete this file to stop it)\nSHELL=/bin/bash\nPATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin\n0 3 * * * root bash %s/infra/pilot/backup.sh --verify >> /var/log/collabiz-backup.log 2>&1\n' "$REPO" > /etc/cron.d/collabiz-backup
  chmod 644 /etc/cron.d/collabiz-backup
  echo "Daily backup at 03:00 server time → /var/backups/collabiz (log: /var/log/collabiz-backup.log). Copy it off this server too."
fi

say "Done"
if [ "$APIONLY" = 1 ]; then
  echo "API:      https://$(grep '^API_DOMAIN=' pilot.env | cut -d= -f2-)  (answers only requests from your Vercel sites)"
  echo "In both Vercel projects (website and admin) set:"
  echo "  API_INTERNAL_URL=https://$(grep '^API_DOMAIN=' pilot.env | cut -d= -f2-)"
  echo "  API_PROXY_SECRET=$(grep '^API_PROXY_SECRET=' pilot.env | cut -d= -f2-)"
fi
if [ "$TUNNEL" = 1 ]; then
  echo "Cloudflare Tunnel: in the tunnel's Public Hostnames add $WEB_DOMAIN and $ADMIN_DOMAIN, each with service HTTP and URL caddy:80."
fi
echo "Website:  https://$WEB_DOMAIN"
echo "Admin:    https://$ADMIN_DOMAIN"
grep -q '^MEET_DOMAIN=' pilot.env && echo "U meet:   https://$(grep '^MEET_DOMAIN=' pilot.env | cut -d= -f2-)  (video; UDP 10000 must be open)"
if [ "$DEMO" = 1 ]; then
  echo "Demo sign-in: asha@voltepc.example / Collabiz#2026 (all demo accounts share this password — demonstration only)."
else
  echo "First-time production setup:"
  echo "  $COMPOSE exec api node dist/db/bootstrap.js --platform-name \"Unite Group Pvt Ltd\""
  echo "  then register the owner on https://$WEB_DOMAIN and run:"
  echo "  $COMPOSE exec api node dist/db/bootstrap.js --super-admin owner@your-domain"
fi
echo "Logs: $COMPOSE logs -f api      Update: git pull && sudo bash infra/pilot/setup.sh      Backup now: sudo bash infra/pilot/backup.sh --verify"
