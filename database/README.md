# COLLABIZ database — one version (migration 0081: POWERROI; 30 Nov 2026)

Files
- collabiz-database.sql — complete database: all 311 tables (82 migrations applied) + demo data. Restore this one.
- collabiz-schema-only.sql — the same structure with no data (for an empty production start).

Contents of the demo data
- 21 organisations, 18 users (demo password for every demo account: Collabiz#2026 — change or remove before real use)
- Unite companies and programmes, catalogue, offers, Unite Solar plans and rate card, energy marketplace,
  28 Smart Collab Finder programmes (Unite Solar partner programmes open; ROOFZ, PRIZO, BPO, ADBUZ, LeadDNA,
  Unite Developers "Coming soon" until approved)
- All companies, people and figures are sample data, labelled as such in the app. No live-site data. No secrets.

Restore (PostgreSQL 16)
  createdb collabiz
  psql -v ON_ERROR_STOP=1 -d collabiz -f collabiz-database.sql
Then set DATABASE_URL=postgres://USER:PASS@HOST:5432/collabiz for the API (see .env.example) and start it.
Encrypted fields in the demo data (authenticator secrets, PAN, bank numbers, messages) use the development key (all zeros).
On a server with its own FIELD_ENCRYPTION_KEY, run `node dist/db/reencrypt-demo.js` once after restoring (setup.sh --demo does this).
Future app updates add migrations; the API's migrate step applies only the new ones (history is in drizzle.__drizzle_migrations).

Production
- Start from collabiz-schema-only.sql (or run the migrations), then run the production bootstrap, which creates no demo
  data: node dist/db/bootstrap.js --platform-name "Unite Group Pvt Ltd", then --super-admin owner@yourdomain after that
  person registers. Never ship the demo accounts.
