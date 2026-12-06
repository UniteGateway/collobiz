#!/usr/bin/env bash
# COLLABIZ — back up the single-server setup: database, uploaded files, row counts and checksums.
#
#   sudo bash infra/pilot/backup.sh [--dir /var/backups/collabiz] [--keep-days 14] [--verify]
#
# Writes <dir>/collabiz-<UTC time>/{db.dump, storage.tgz, rowcounts.txt, SHA256SUMS} (readable by root only),
# the same layout as infra/backup/backup.sh, so infra/backup/restore.sh restores it.
# --verify  restores the new backup into a temporary database next to the live one, checks every table's row count
#           matches, then drops the temporary database. The live database is never touched.
# --keep-days N  deletes this script's own backup folders (collabiz-*) in <dir> older than N days (default 14; 0 keeps all).
# setup.sh installs a daily run of this script (with --verify) unless given --no-backups.
# Not included: pilot.env. Keep FIELD_ENCRYPTION_KEY in a password manager; without it saved bank and PAN details are
# unreadable. Copy the backup folder off this server too (another machine or encrypted cloud storage).
set -euo pipefail
umask 077  # backups hold personal and financial data
cd "$(dirname "$0")"
DIR=/var/backups/collabiz; KEEP=14; VERIFY=0
while [ $# -gt 0 ]; do case "$1" in
  --dir) DIR="$2"; shift 2;; --keep-days) KEEP="$2"; shift 2;; --verify) VERIFY=1; shift;; *) echo "Unknown option $1"; exit 2;; esac; done
[ -f pilot.env ] || { echo "infra/pilot/pilot.env not found: run setup.sh first"; exit 2; }
FILE=docker-compose.pilot.yml; grep -q '^API_DOMAIN=' pilot.env && FILE=docker-compose.api.yml
COMPOSE="docker compose -f $FILE --env-file pilot.env"
PSQL="$COMPOSE exec -T -e PGOPTIONS=-cclient_min_messages=warning postgres psql -v ON_ERROR_STOP=1 -U collabiz_app"
COUNTS="select table_name || '=' || (xpath('/row/c/text()', query_to_xml('select count(*) as c from public.' || quote_ident(table_name), false, true, '')))[1]::text from information_schema.tables where table_schema='public' order by 1"

OUT="$DIR/collabiz-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT"
trap 'echo "BACKUP FAILED — see the message above. Partial folder: $OUT" >&2' ERR
$COMPOSE exec -T postgres pg_dump --format=custom --no-owner --no-privileges -U collabiz_app collabiz > "$OUT/db.dump"
[ "$(stat -c %s "$OUT/db.dump")" -gt 10000 ] || { echo "Database dump is unexpectedly small" >&2; false; }
$COMPOSE exec -T api tar -C /data/storage -czf - . > "$OUT/storage.tgz"
$PSQL -d collabiz -Atq -c "$COUNTS" > "$OUT/rowcounts.txt"
(cd "$OUT" && sha256sum db.dump storage.tgz rowcounts.txt > SHA256SUMS)
echo "Backed up to $OUT ($(du -sh "$OUT" | cut -f1), $(wc -l < "$OUT/rowcounts.txt") tables)"

if [ "$VERIFY" = 1 ]; then
  CHECK=collabiz_restore_check
  (cd "$OUT" && sha256sum -c --quiet SHA256SUMS)
  $PSQL -d postgres -q -c "drop database if exists $CHECK" -c "create database $CHECK"
  $COMPOSE exec -T postgres pg_restore --no-owner --no-privileges --exit-on-error -U collabiz_app -d $CHECK < "$OUT/db.dump"
  if diff -q "$OUT/rowcounts.txt" <($PSQL -d $CHECK -Atq -c "$COUNTS") >/dev/null; then RESULT="VERIFIED: restored copy has the same row count in every table"
  else RESULT="VERIFY FAILED: restored copy's row counts differ"; fi
  $PSQL -d postgres -q -c "drop database $CHECK"
  tar -tzf "$OUT/storage.tgz" >/dev/null
  echo "$RESULT" | tee "$OUT/VERIFY.txt"
  case "$RESULT" in VERIFIED*) ;; *) exit 1;; esac
fi

if [ "$KEEP" -gt 0 ]; then
  find "$DIR" -mindepth 1 -maxdepth 1 -type d -name 'collabiz-*' -mtime +"$KEEP" -print -exec rm -rf {} + | sed 's/^/Removed old backup /'
fi
