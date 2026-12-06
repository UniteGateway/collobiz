#!/usr/bin/env bash
# COLLABIZ — check a server before setup. Read-only: it installs and changes nothing, and prints no secrets.
#
#   bash infra/pilot/check-server.sh [--web collabiz.example.com --admin admin.collabiz.example.com]
#
# Checks the operating system, CPU, memory, free disk, chip type, whether ports 80/443 are free, the public IP
# address, and (with --web/--admin) whether each domain's DNS already points at this server.
# Ends with READY, READY WITH WARNINGS or NOT READY. Exit code 1 only for NOT READY.
set -uo pipefail
WEB=""; ADMIN=""
while [ $# -gt 0 ]; do case "$1" in
  --web) WEB="$2"; shift 2;; --admin) ADMIN="$2"; shift 2;; *) echo "Unknown option $1"; exit 2;; esac; done
FAIL=0; WARN=0
ok()   { printf '  \033[32mOK\033[0m    %s\n' "$*"; }
warn() { printf '  \033[33mWARN\033[0m  %s\n' "$*"; WARN=$((WARN + 1)); }
bad()  { printf '  \033[31mFAIL\033[0m  %s\n' "$*"; FAIL=$((FAIL + 1)); }

echo "COLLABIZ server check"
# Operating system
if [ -r /etc/os-release ]; then . /etc/os-release; OS="${PRETTY_NAME:-$ID}"; else OS="unknown"; ID=""; VERSION_ID=""; fi
case "$ID:$VERSION_ID" in
  ubuntu:22.04|ubuntu:24.04) ok "System: $OS";;
  ubuntu:*|debian:*) warn "System: $OS (tested on Ubuntu 22.04 and 24.04; this should work)";;
  *) warn "System: $OS (setup is written for Ubuntu or Debian; other systems need Docker installed by hand)";;
esac
# Chip
ARCH=$(uname -m)
case "$ARCH" in x86_64|amd64) ok "Chip: $ARCH";; aarch64|arm64) warn "Chip: $ARCH (ARM should work but is less tested than x86_64)";; *) bad "Chip: $ARCH is not supported";; esac
# CPU and memory
CPU=$(nproc 2>/dev/null || echo 0)
MEM_GB=$(awk '/MemTotal/ {printf "%d", ($2 / 1048576) + 0.5}' /proc/meminfo 2>/dev/null || echo 0)
if [ "$CPU" -ge 4 ]; then ok "CPU cores: $CPU"; elif [ "$CPU" -ge 2 ]; then warn "CPU cores: $CPU (4 recommended; builds will be slow)"; else bad "CPU cores: $CPU (at least 2 needed)"; fi
if [ "$MEM_GB" -ge 16 ]; then ok "Memory: ${MEM_GB} GB (enough for the optional self-hosted AI too)"
elif [ "$MEM_GB" -ge 8 ]; then ok "Memory: ${MEM_GB} GB (16 GB or more if you add the self-hosted AI)"
elif [ "$MEM_GB" -ge 4 ]; then warn "Memory: ${MEM_GB} GB (8 GB recommended; fine for a small demo)"
else bad "Memory: ${MEM_GB} GB (at least 4 GB needed)"; fi
# Disk
DISK_GB=$(df -BG --output=avail / 2>/dev/null | tail -1 | tr -dc '0-9'); DISK_GB=${DISK_GB:-0}
if [ "$DISK_GB" -ge 80 ]; then ok "Free disk: ${DISK_GB} GB"; elif [ "$DISK_GB" -ge 30 ]; then warn "Free disk: ${DISK_GB} GB (80 GB recommended for images, uploads and 14 days of backups)"; else bad "Free disk: ${DISK_GB} GB (at least 30 GB needed)"; fi
# Docker
if command -v docker >/dev/null 2>&1; then ok "Docker: $(docker --version 2>/dev/null | cut -d, -f1) (setup uses it as is)"; else ok "Docker: not installed (setup installs it)"; fi
# Ports 80 and 443 must be free for HTTPS (unless an earlier COLLABIZ setup is already using them)
for p in 80 443; do
  USER_OF=$( (ss -ltnpH "sport = :$p" 2>/dev/null || true) | head -1)
  if [ -z "$USER_OF" ]; then ok "Port $p: free"
  elif echo "$USER_OF" | grep -q -E 'docker-proxy|caddy'; then ok "Port $p: used by Docker (an earlier COLLABIZ setup?)"
  else
    PROG=$(printf '%s' "$USER_OF" | sed -n 's/.*users:(("\([^"]*\).*/\1/p')
    bad "Port $p: already used by ${PROG:-another program} — stop it (for example Apache or Nginx) or use a different server"
  fi
done
# Public IP
if curl -fsS --max-time 10 -o /dev/null https://registry-1.docker.io/v2/ 2>/dev/null || curl -sS --max-time 10 -o /dev/null -w '%{http_code}' https://registry-1.docker.io/v2/ 2>/dev/null | grep -q '^401$'; then ok "Internet: Docker images can be downloaded"
else bad "Internet: cannot reach the Docker image registry (needed to download PostgreSQL, Redis, Caddy and Node images)"; fi
PUB=$(curl -fsS --max-time 8 https://api.ipify.org 2>/dev/null || curl -fsS --max-time 8 https://ifconfig.me 2>/dev/null || true)
LOCAL_IPS=$(hostname -I 2>/dev/null || true)
if [ -z "$PUB" ]; then warn "Public IP: could not look it up (api.ipify.org and ifconfig.me unreachable); check it with your provider"
else
  ok "Public IP: $PUB"
  if echo " $LOCAL_IPS " | grep -q " $PUB "; then ok "Network: the public IP is on this server (data centre or cloud server)"
  else warn "Network: this server is behind a router or NAT (local addresses: ${LOCAL_IPS:-none}). Forward ports 80 and 443 to it, or use --tunnel (Cloudflare Tunnel, no port forwarding)"; fi
fi
# DNS
for d in $WEB $ADMIN; do
  IPS=$(getent ahostsv4 "$d" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')
  if [ -z "$IPS" ]; then warn "DNS: $d does not resolve yet (add an A record pointing at ${PUB:-the public IP of this server})"
  elif [ -n "$PUB" ] && echo " $IPS" | grep -q " $PUB "; then ok "DNS: $d → $PUB"
  else warn "DNS: $d → $IPS (not ${PUB:-the public IP of this server}; fine only if you use --tunnel or a proxy in front)"; fi
done
[ -z "$WEB$ADMIN" ] && echo "  (pass --web and --admin to also check DNS)"

echo
if [ "$FAIL" -gt 0 ]; then echo "NOT READY: fix the FAIL lines above, then run this again."; exit 1
elif [ "$WARN" -gt 0 ]; then echo "READY WITH WARNINGS: read the WARN lines above. Setup can run."
else echo "READY: run infra/pilot/setup.sh (see docs/deploy-single-server.md)."; fi
