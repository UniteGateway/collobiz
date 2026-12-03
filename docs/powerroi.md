# POWERROI: Calculate. Compare. Invest.

A renewable energy investment calculator inside COLLABIZ (menu: Find & win business → POWERROI; web `/powerroi`). The
calculation engine is a separate package, so POWERROI can later run as its own app without being rebuilt. Every number
comes from the user's inputs. No paid AI is used and nothing is hard-coded as a result.

## What is built
| Area | Status |
|---|---|
| **Engine** `packages/powerroi` (pure TypeScript) | Covers: solar, wind, own-solar generation cost and LCOE, standalone BESS (ageing and replacement), multiple charging sources, hybrid hour-by-hour energy balance (AC/DC coupling, delivered vs target CUF), IEX time-block dispatch, loans (EMI, moratorium, quarterly/annual, balloon, fees, interest during construction, prepayment, zero interest, 100% equity), 25-year cash flows, IRR, NPV, DSCR, payback, captive / group captive / open access / behind-the-meter / net metering, BOOT / RESCO / leasing, sensitivity (tornado, heatmap, sweep, scenarios) and comparison |
| **Formula tests** | 30 tests, including every figure on the blueprint's BESS dashboard: 9,000/10,000 kWh, ₹1.6425 Cr / ₹1.095 Cr, ₹54.75 L, 13.6875%, 7.31 years, ₹50.75 L after O&M, EMI ₹4.05 L, surplus ₹2.11 L, DSCR 1.04, 7.88 years, tariff bars 42.54 / 67.17 / 83.60 L. Edge cases covered: zero interest, zero production, 100% equity, insufficient charging, impossible cycling, negative margins |
| **Calculators (web)** | Solar, Wind, Standalone BESS (with a charging-source editor), Hybrid (with energy-flow diagram), IEX trading (manual prices or CSV), Solar generation cost, Bank loan / EMI (tenure comparison 5–20 years), Captive / group captive, BOOT / RESCO / leasing. Results update on every change |
| **Results** | KPI cards; 25-year cash flow (revenue, gross margin, EBITDA, profit after financing and equity cash flow kept separate); loan schedule; equity-IRR tornado; annual generation, battery capacity and cash-flow charts |
| **Saved projects** | Private by default. Can be shared with the user's organisation as read-only. Scenarios are stored per project. Formula version is recorded |
| **Compare** | 2–8 projects side by side, normalised per ₹ crore, per export MW and per MWh. The best value is highlighted per metric, with no overall winner |
| **Excel** | Assumptions sheet you can edit. Cash flow sheet with live formulas (tariff → revenue → EBITDA → equity cash flow, DSCR). Returns sheet with a live `IRR()` |
| **Reports** | Print-ready A4 (portrait or landscape) report, DPR outline or investor proposal, branded COLLABIZ, Unite Solar or your company; saved as PDF from the browser. Each one is recorded in the project's history |
| **COLLABIZ integration** | **Convert to Business Opportunity**: the member ticks what may be shared, the approval is recorded, and a *draft* business offer opens for review. COLLABIZ checks offers before they go live, so nothing is published automatically. Plus links to the Smart Collab Finder, consortium builder and investment opportunities |
| **Admin** | Admin → POWERROI defaults: override the starting values of any calculator. The override is validated by running the model and recorded in the audit log |

## Rules the engine keeps
- Battery: it is never a source of energy. Degradation and replacement are explicit; a zero-cost replacement or a battery that never ages is flagged.
- Hybrid: solar used for charging is not also counted as exported. Delivered CUF is calculated and compared with the target, never assumed.
- Consolidated solar + BESS: own solar costs enter through capex, loans and O&M, never also as an internal charging tariff.
- Average generation cost (undiscounted) and discounted LCOE are separate figures.
- IEX: prices are only what you enter or import. An adapter for licensed exchange data can be added; no live prices are assumed.
- Captive / group captive: eligibility is checked against rules you configure (26% equity and 51% consumption by default). This is not a legal determination.

## Differences from the master prompt, and why
- **Stack.** POWERROI uses COLLABIZ's stack (NestJS + Drizzle + PostgreSQL, existing login and design system) instead of Supabase and shadcn. The prompt asked to reuse the existing architecture, and a second database or auth stack would disturb existing modules.
  - Access control is enforced in the API: the creator, plus the organisation only when the project is shared. The engine package is standalone, so a separate deployment later can use any database.
- **PDF.** Reports print to PDF from the browser, the same way as other COLLABIZ documents. React PDF is not added.
- **Charts.** Charts are small built-in SVG charts. Recharts is not added.
- **Database tables.** There are 6 tables instead of 21: projects, scenarios, comparisons, reports, assumptions and shares. Inputs and summaries are stored as JSON, and cash flows and amortisation are recalculated from inputs rather than stored, so they can never go stale. Users, organisations and audit logs are COLLABIZ's own tables.
- **Not built yet:**
  - mobile-app (Expo) screens: the web pages are responsive on phones;
  - a standalone PWA wrapper and subscription gating;
  - the authorised IEX data adapter (needs a data licence);
  - SOLBID submission, which can use the existing SOLBID integration once you approve sending project data;
  - 15-minute charging schedules for the multi-source BESS: the IEX calculator already supports 15-minute blocks, but the BESS charging sources use daily availability.

## Code
- Engine: `packages/powerroi/src` (`finance`, `cashflow`, `generation`, `bess`, `dispatch`, `hybrid`, `commercial`, `analysis`, `registry`). Tests: `engine.test.ts`.
- API: `apps/api/src/modules/powerroi/powerroi.controller.ts`; migration `0081_powerroi`; tests in `apps/api/test/powerroi.e2e.ts` (7).
- Web: `apps/web/components/powerroi/*` and `app/(app)/powerroi/*`. Admin: `apps/admin/app/(console)/powerroi`.
- Browser test: "POWERROI · BESS blueprint figures, save, report, convert…" (desktop and phone).
