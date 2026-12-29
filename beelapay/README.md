# Beelapay — South Sudan MVP

Production-oriented project foundations for the Beelapay multi-currency family-finance platform (Phase 1 / South Sudan MVP), built against the previously-approved planning package (`documentation/`).

**This is a phased build, not full business functionality yet.** Identity/Auth (M01), KYC/Compliance (M02), Family & Relationship Management (M03), Account & Wallet Management (M04), the Double-Entry Ledger (M05), the FX & Currency Engine foundation (M06), Payment Orchestration & Transaction Processing (M07), Merchant & E-Payments (M08), USSD & SMS (M09), the Administration & Financial Operations Platform (M10 — RBAC, maker-checker approvals, audit/masking, dashboard, customer management), Reconciliation (M11), the complete Flutter mobile application (26 customer screens, Android/iOS platform configuration) and the complete React web Progressive Web App (every named customer/merchant/admin screen, installable with an offline-safe app shell, update notification and network recovery, and holding to the brief's security constraints structurally rather than by convention — see `documentation/18_Web_PWA_Implementation.md`) are all fully implemented end-to-end across web, API and mobile (the admin platform remains web-only, by the same WEB/ADMIN split decision made for every earlier admin surface — mobile is customer-facing only, by design). **TDR-001 is approved (Option B)** — the ledger (`packages/financial-core`) is a real double-entry accounting engine against a dedicated PostgreSQL database, not a placeholder; see `documentation/11_M03-M06_Financial_Core_Implementation.md` for the full record. Every M07 payment provider (bank/SSIPSS, mobile money) is a sandbox mock adapter — see `documentation/12_M07_Payment_Orchestration_Implementation.md`. M08's merchant/QR flows reuse that same payment lifecycle; M09's USSD gateway and SMS notification adapter are likewise mock/sandbox channels — see `documentation/13_M08_M09_Merchant_USSD_SMS_Implementation.md` and the separate `documentation/14_M08_M09_Provider_Configuration_Requirements.md`. M10 introduces maker-checker ("four-eyes") approval for five sensitive financial operations (ledger transaction reversal, payment reversal/refund, wallet freeze/unfreeze, merchant-refund-request endorsement) — see `documentation/15_M10_Admin_Operations_Access_Control_Implementation.md` and `documentation/16_M11_Reconciliation_Implementation.md`. **A premium UI/UX redesign pass has since been completed** across the web PWA and the Flutter mobile app — refined navy/emerald design tokens, premium gradient wallet cards, skeleton loaders, consistent status badges, zero-dependency financial charts, a modern mobile bottom nav, and confirmation screens for settled financial actions, with every existing API integration, route and business-logic call site left unchanged (179/179 tests still pass); see `documentation/21_UI_UX_Redesign.md`. **An independent QA/Security/Production-Readiness audit has since been performed** across the full web, mobile and backend system — it found and fixed one critical IDOR vulnerability (wallet freeze/unfreeze had no ownership check), triaged dependency vulnerabilities, added true-concurrency financial-integrity tests, closed a CI gap and a Docker boot-blocking bug, and reached a **CONDITIONAL GO** release-readiness verdict; see `documentation/20_QA_Security_Production_Readiness_Audit.md` for the full findings and `documentation/19_Production_Readiness_Operations.md` for the deployment/backup/DR/incident-response operational playbook.

## Repository tree

```
beelapay/
├── apps/
│   ├── web/                  React + Vite + Tailwind Progressive Web App (customer/merchant/admin) — see `documentation/18_Web_PWA_Implementation.md`
│   │   ├── src/
│   │   │   ├── api/           Axios client (correlation IDs, token refresh, friendly network-error classification), TanStack Query setup (global error-toasting)
│   │   │   ├── components/    Reusable UI — AppShell (responsive sidebar + mobile drawer), DataTable/Pagination/States, Toast, ConfirmDialog, NetworkStatusBanner, UpdateNotification, TextField, Button, ProtectedRoute
│   │   │   ├── hooks/          useIdempotencyKey (stable key per payment attempt, reused across retries)
│   │   │   ├── features/
│   │   │   │   ├── auth/       Login/Register pages, AuthContext, auth API calls
│   │   │   │   ├── wallet/     Wallet list/detail, transfers, transaction history (M04/M05)
│   │   │   │   ├── family/     Family management — invite, accept, permissions, limits (M03)
│   │   │   │   ├── fx/         Currency conversion — quote/lock/convert (M06)
│   │   │   │   ├── payments/   Transfers, beneficiaries, transaction history, notifications, QR payments, receipts (M07)
│   │   │   │   ├── merchants/  7 dedicated merchant screens (dashboard/profile/payment-requests/transactions/settlement/reports/settings) + admin merchant/SMS/USSD monitoring + financials drill-down (M08/M09/M10)
│   │   │   │   ├── admin/      Ledger inspection + maker-checker-gated ops, payment/provider monitoring, Admin Operations Platform dashboard, customer management, KYC management, risk alerts, audit logs, system configuration, approvals queue, reconciliation (M07/M10/M11)
│   │   │   │   └── dashboard/  Wallet/family summary dashboard (real data)
│   │   │   └── test/           Vitest setup
│   │   ├── public/             PWA icon set (manifest/apple-touch/favicon)
│   │   ├── Dockerfile, nginx.conf, tailwind.config.js, vite.config.js (vite-plugin-pwa), eslint.config.js
│   │   └── README.md
│   │
│   ├── api/                   Node.js + Express backend
│   │   ├── src/
│   │   │   ├── config/        env validation (Zod), logger (pino, redacted), MongoDB connection, countryConfig (active currencies/limits)
│   │   │   ├── middleware/     requestContext (correlation IDs), auth (JWT), rbac, validate (Zod), errorHandler (incl. ledger-error mapping)
│   │   │   ├── models/         User, RefreshToken, Wallet, Family, FamilyMember, FamilyInvitation, FxRate, FxQuote, Payment, Beneficiary, ProviderCallback, DeadLetter, ProviderConfig, Notification, Merchant, MerchantPaymentRequest, MerchantRefundRequest, UssdSession, SmsConfig, SmsMessage, ApprovalRequest, ReconciliationBatch, ReconciliationRecord (Mongoose)
│   │   │   ├── modules/
│   │   │   │   ├── health/      GET /api/v1/health
│   │   │   │   ├── auth/        register/login/refresh/me
│   │   │   │   ├── wallet/      create/activate/freeze/unfreeze/balance/history/transfer (M04)
│   │   │   │   ├── family/      master/attached accounts, invitations, permissions, limits (M03)
│   │   │   │   ├── fx/          rate/quote/lock/convert (M06)
│   │   │   │   ├── payments/    payment lifecycle state machine, provider adapters, webhooks, compliance screening, beneficiaries, notifications (M07); merchant-QR payment type + refund branch (M08)
│   │   │   │   ├── merchants/   merchant registration/profile/KYB/approval, dashboard (balance/transactions/settlements/reports), dynamic QR payment requests, customer-facing /pay/resolve, refund requests (M08)
│   │   │   │   ├── ussd/        *247# mock gateway endpoint, stateful session engine, the 10 USSD journeys, admin session monitoring (M09)
│   │   │   │   ├── reconciliation/ CSV statement import (provider/bank), exact-reference + amount/currency/date-tolerance matching, duplicate detection, investigation/resolution, reports, internal-ledger check (M11)
│   │   │   │   └── admin/       dashboard, customer management (search/masked profile/restricted documents/audit history), account status, KYC review, ledger inspection + maker-checker-gated reversal/freeze, approvals queue (decide/cancel), payment/dead-letter/provider-config monitoring + maker-checker-gated reversal/refund (M07), merchant/KYB management + transactions/settlements/balance + maker-checker-gated refund-request endorsement (M08), SMS/USSD channel monitoring (M09), reconciliation routes (M11) (M10)
│   │   │   ├── services/fxRateProvider/  sandbox FX rate provider (adapter pattern)
│   │   │   ├── services/paymentProviders/  sandbox mock payment provider adapters — bank/SSIPSS, MoMo, mGurush (M07)
│   │   │   ├── services/sms/     mock SMS notification adapter — typed messages, simulation modes, outbound log (M09)
│   │   │   ├── utils/ApiError.js, utils/mask.js (role-based field masking, M10)
│   │   │   ├── app.js, server.js
│   │   ├── tests/              auth.test.js, kyc.test.js, profile.test.js, health.test.js, financialCore.test.js, payments.test.js, merchants.test.js, ussdSms.test.js, adminOps.test.js (M10/M11) (+ in-memory Mongoose mocks and the real ledger Postgres — see below)
│   │   ├── Dockerfile, eslint.config.js
│   │   └── README.md
│   │
│   └── mobile/                 Flutter/Dart customer app (Android + iOS)
│       ├── lib/
│       │   ├── core/            theme, network (Dio client), storage (secure tokens), notifications, router
│       │   └── features/
│       │       ├── auth/         login/register screens, Riverpod providers, auth API
│       │       ├── wallet/       wallet list/detail/transfer screens (M04/M05)
│       │       ├── family/       family management screen (M03)
│       │       ├── fx/           currency conversion screen (M06)
│       │       ├── payments/     payment initiation/confirmation, beneficiaries, receipts, notifications (M07, customer-only — admin monitoring is web-only)
│       │       ├── merchants/    merchant QR scanning + payment confirmation (M08, customer-only — merchant portal/admin monitoring is web-only)
│       │       └── dashboard/    wallet/family summary dashboard (real data)
│       ├── test/widget_test.dart
│       └── README.md           ⚠️ see "Outstanding decisions" — not build-verified in this environment
│
├── packages/
│   ├── shared/                 Design tokens (colors, type, spacing) — single source for the web Tailwind theme; format.js — BigInt-exact currency/date formatting, the one shared implementation used everywhere on web (no duplicated financial logic in the frontend)
│   ├── api-contracts/          OpenAPI spec + Zod schemas shared by API (validation) and web (forms)
│   └── financial-core/         Double-entry Ledger Posting Service (TDR-001, APPROVED) — money.js, chartOfAccounts.js, ledgerRepository.js, postingService.js (post/reverse/refund/hold), PostgreSQL schema/migrations 001-003
│
├── infrastructure/
│   ├── docker/                 docker-compose.yml (mongodb, postgres-ledger, api, web, ledger-migrate job), mongo-init/
│   └── environments/           .env.example templates for development/testing/staging/production
│
├── .github/workflows/ci.yml    Lint + test (api, web), ledger migration dry-run against ephemeral Postgres, Docker builds
├── documentation/              The approved planning documents (TDR-001, PRD, architecture, etc.) plus per-module implementation records 10-18
├── scripts/                     bootstrap-dev.sh, verify-all.sh
└── package.json                 npm workspaces root
```

## Implemented foundations

| Area | What's real | What's a placeholder |
|---|---|---|
| **Identity & Auth (M01)** | Two-step registration (OTP-gated), login with account lockout, refresh-token rotation with reuse detection, logout, forgot/reset password, transaction PIN, profile management, device/session management, consent management, RBAC (10-role matrix) — see `documentation/10_M01_M02_Identity_KYC_Implementation.md` | Social/SSO login, MFA beyond OTP, device-binding risk scoring |
| **KYC/Compliance (M02)** | Document upload to private storage, submission routed through a sandbox identity-verification provider (adapter pattern, never auto-approves), the exact 8-state KYC workflow with guarded transitions, compliance-officer review/decision endpoints | Real KYC vendor integration (sandbox only, by instruction) |
| **Family & Relationship Management (M03)** | Master/attached accounts, invitations (sandbox token delivery), shared-wallet permissions, private-attached-account access boundary, daily/monthly spending limits enforced against real ledger debits, suspend/reactivate — see `documentation/11_M03-M06_Financial_Core_Implementation.md` | Multi-master families, nested/sub-family hierarchies |
| **Account & Wallet Management (M04)** | Multi-currency wallets (9 currencies modeled; SSP/USD active for the South Sudan MVP configuration), create/activate/freeze/unfreeze, available/ledger/pending/held balances, transaction history, same-currency transfers | Country Configuration Engine is a static form (`countryConfig.js`), not a per-country/tier records table |
| **Double-Entry Ledger (M05)** | A **real** double-entry accounting engine (`packages/financial-core`) against a dedicated PostgreSQL database: chart of accounts, balanced per-currency postings enforced at the DB trigger level, append-only journal, idempotency keys, holds, compensating-entry reversals, partial refunds, `BigInt`-only money math, row-level locking for concurrency safety — **never a mock represented as real settlement** | No real bank/payment-rail connection (by design — this is the internal ledger foundation) |
| **FX & Currency Engine (M06)** | Sandbox rate provider (adapter pattern), fee + spread, guaranteed recipient amount via exact-fraction arithmetic, quote expiration/locking, stale-rate protection, 5-leg atomic conversion postings | No real market-data vendor (sandbox only, by instruction); spread captured via rate-shaving, not a separate ledger leg |
| **Payment Orchestration (M07)** | Explicit payment lifecycle state machine (INITIATED→VALIDATED→AUTHORIZED→PROCESSING→POSTED→SETTLED, plus PENDING/FAILED/REVERSED/REFUNDED/REJECTED/UNDER_REVIEW), wallet-to-wallet/P2P/external-payout payment types, beneficiary management, PIN + spending-limit + compliance-screening confirmation flow, mock provider adapters (bank/SSIPSS, MoMo, mGurush) with 7 configurable simulation modes, signed-webhook verification with replay protection, dead-letter queue + manual exception recovery, receipts, in-app notifications, admin reversal/refund — see `documentation/12_M07_Payment_Orchestration_Implementation.md` | Real provider credentials/certification (sandbox mocks only, by instruction); push-delivered notifications (in-app record only); no cron — stale-payment sweep is a manual admin trigger |
| **Merchant & E-Payments (M08)** | Merchant registration/business profile/KYB (reusing the M02 document pipeline)/approval workflow, ledger-only settlement account, merchant dashboard (settlement balance, transaction/settlement history, daily/monthly reporting), dynamic QR payment requests (unique reference, fixed or open amount, 10-minute TTL) reusing M07's full payment-confirmation pipeline (PIN/limits/compliance) as `type: merchant_payment`, application-level duplicate-payment prevention at both initiation and settlement, 1.5% merchant discount fee split, merchant-filed/finance-decided refund-request workflow — see `documentation/13_M08_M09_Merchant_USSD_SMS_Implementation.md` | No real merchant-acquiring/card-network integration (ledger-only settlement, by design for this MVP phase) |
| **USSD & SMS (M09)** | *247# stateful session engine (idle + confirmation-specific timeouts, retry-limited abort, request-replay guard that is the actual no-duplicate-execution mechanism) implementing all 10 brief journeys (registration through help/support) against the existing wallet/payment/beneficiary/PIN services; a mock SMS notification adapter (OTP, registration, debit/credit, payment confirmation, security alerts) with a runtime-configurable simulation mode (success/failure/delayed/outage) and a durable outbound log — see `documentation/13_M08_M09_Merchant_USSD_SMS_Implementation.md` and `documentation/14_M08_M09_Provider_Configuration_Requirements.md` | No real telco/USSD aggregator or SMS gateway credentials/registration (mock gateway endpoints only, by instruction); USSD transacts in SSP only |
| **Admin Operations Platform (M10)** | Seven distinct admin-portal roles (super_admin, admin, finance_operator, finance_approver, compliance, support, merchant_operator) each with their own route-level RBAC groups; maker-checker ("four-eyes") approval for 5 sensitive financial operations (ledger-transaction reversal, payment reversal/refund, wallet freeze/unfreeze, merchant-refund-request endorsement) via a pending `ApprovalRequest` + a separate approver decision, with a hard maker≠checker rule enforced even for admin/super_admin; role-based field masking (`mask.js`) on customer PII/financial identifiers; audit events extended with IP address + approval linkage; an operational dashboard (customers/wallets/KYC/transaction volume & trend/merchants/risk alerts); customer search/masked-profile/restricted-document/audit-history endpoints; merchant transaction/settlement/balance read endpoints — see `documentation/15_M10_Admin_Operations_Access_Control_Implementation.md` | No separate file-export pipeline for reports (role-gated JSON reads only — nothing in the brief calls for a specific export file format) |
| **Reconciliation (M11)** | CSV provider-statement and bank-statement import (checksum-based whole-batch duplicate rejection + per-row duplicate detection across batches); matching engine (exact-reference match with amount/currency re-verification, then amount+currency+date-tolerance fallback, never force-matching an ambiguous candidate); unmatched/exception queues; investigation notes + one-way resolution (manual match / write-off / duplicate-ignored / escalated-to-provider) preserving resolution history; per-provider reconciliation reports; internal ledger reconciliation (recomputed-vs-cached wallet balance check reused from M05 across every wallet) — see `documentation/16_M11_Reconciliation_Implementation.md` | No real provider/bank statement feed integration (CSV upload only, by design for this MVP phase — matches the sandbox-everything-else pattern) |
| **Mobile Application (Flutter, Android & iOS)** | All 26 customer screens, each calling a real backend endpoint (including a new `POST /wallets/:id/deposits` added this phase for "Add/fund money" — see `documentation/17_Mobile_App_Implementation.md` §2); Riverpod + Dio + `go_router`; secure token storage with automatic session expiry; biometric unlock + transaction-PIN app lock (2-minute background threshold, checked from cold start too); real network-failure classification (offline/timeout/server-unavailable/session-expired/validation/conflict) with consistent recovery UI; client-side duplicate-submission guard (stable idempotency key + in-flight latch) layered on top of the server's existing `Idempotency-Key` contract; deep linking (`beelapay://pay`, `/wallet/:id`, `/family/invitations/accept`); hand-authored Android platform config (manifest, Gradle, a real generated debug keystore, real launcher icons) — see `documentation/17_Mobile_App_Implementation.md` | **No Flutter/Dart SDK, Android SDK or Xcode in this sandbox — `flutter analyze`/`test`/`build` could not be run here** (§5/§7 of the mobile doc); iOS's `Runner.xcodeproj/project.pbxproj` was deliberately not hand-authored (unlike every other platform file) since it cannot be safely hand-typed without Xcode — one `flutter create --platforms=ios .` regenerates it, preserving everything else already written; Universal Links (`https://` deep links) not declared on either platform (custom-scheme links work today); release Android builds are signed with the debug keystore, not a production key; deposits resolve synchronously (a deliberate, documented simplification vs. M07's async external-payout pipeline) |
| **Web Progressive Web App (full brief)** | Every named customer/merchant/admin screen (installable PWA: real icon set, `registerType: 'prompt'` service worker, offline-safe app shell precache, update-available notification, offline/online network-recovery banner); shared UX primitives (responsive sidebar + mobile drawer navigation, accessible searchable/paginated tables, loading/empty/error states, confirmation dialogs on every financial/admin action, toast notifications, a shared BigInt-exact currency/date formatting module reused everywhere — no duplicated financial logic in the frontend); a new system-wide audit-log endpoint for the Audit logs screen; a real duplicate-submission bug found and fixed (idempotency-key reuse across payment retries) — see `documentation/18_Web_PWA_Implementation.md` | Client-side pagination/search only (no server-side paging contract); QR payments are pay-by-reference, not a camera scanner (mirrors the web's existing fallback — the real scanner is the mobile app); merchant settlement-currency editing/account closure not exposed (no backend endpoint) |
| **API** | Correlation-ID propagation, structured JSON logging (secrets redacted), centralized error handling (incl. ledger-typed-error mapping), Zod request validation, OpenAPI docs at `/api/docs` (111 documented paths), health check, audit logging (incl. IP address + approval linkage), signed-URL private document access, role-based field masking, maker-checker approval workflow, the full M03-M11 financial core + payment orchestration + merchant/USSD/SMS channels + admin operations platform + reconciliation | — |
| **Mobile** | All 26 brief screens (splash/onboarding/auth/PIN/KYC/dashboard/wallets/add-money/send-money/beneficiaries/receive-money/transaction history+details/family/spending limits/FX/QR scanner/merchant pay/notifications/profile/security/help), Dio client with the identical correlation-id/refresh pattern as web, secure token storage (incl. a persisted per-installation device fingerprint) plus biometric/PIN app-lock, deep linking, push-notification interface | Not build-verified here (no Flutter/Dart SDK, Android SDK or Xcode in this sandbox — see `documentation/17_Mobile_App_Implementation.md` §5/§7); `Runner.xcodeproj` not generated (same root cause); consent management, the admin ledger console, the payment/provider monitoring dashboard, the merchant/SMS/USSD monitoring views, and the entire M10/M11 admin operations platform remain web-only |
| **Infra** | Docker Compose (Mongo + Postgres + api + web + a migration job), per-environment `.env.example` templates, GitHub Actions CI | Actual deployment target (ECS/Fly/Render/etc.) not chosen |

## Installation commands

```bash
# 1. Clone / open the repository, then from the repo root:
./scripts/bootstrap-dev.sh      # copies .env.example files, runs npm install

# 2. Start local MongoDB + PostgreSQL (requires Docker):
docker compose -f infrastructure/docker/docker-compose.yml up -d mongodb postgres-ledger

# 3. Apply ledger migrations:
npm run migrate:ledger

# 4. Start the API (terminal 1):
npm run dev:api        # http://localhost:4000 — docs at /api/docs

# 5. Start the web app (terminal 2):
npm run dev:web         # http://localhost:5173

# 6. Mobile (separate machine with Flutter SDK installed — see apps/mobile/README.md):
cd apps/mobile && flutter pub get && flutter run
```

Run everything Docker Compose builds instead:
```bash
docker compose -f infrastructure/docker/docker-compose.yml up --build
docker compose -f infrastructure/docker/docker-compose.yml run --rm ledger-migrate
```

Run the same checks CI runs, locally:
```bash
./scripts/verify-all.sh
```

## Environment variables

See `apps/api/.env.example`, `apps/web/.env.example`, `apps/mobile/.env.example`, and the per-environment templates in `infrastructure/environments/`. Summary of what each app needs:

**API** (`apps/api/.env`): `NODE_ENV`, `PORT`, `LOG_LEVEL`, `MONGODB_URI`, `LEDGER_DATABASE_URL`, `JWT_ACCESS_SECRET`, `JWT_ACCESS_TTL`, `JWT_REFRESH_SECRET`, `JWT_REFRESH_TTL`, `WEB_APP_ORIGIN`, `RATE_LIMIT_WINDOW_MS`, `RATE_LIMIT_MAX`, the identity/KYC module's: `OTP_TTL_SECONDS`, `OTP_MAX_ATTEMPTS`, `OTP_RESEND_COOLDOWN_SECONDS`, `LOGIN_MAX_ATTEMPTS`, `LOGIN_LOCKOUT_MINUTES`, `PIN_MAX_ATTEMPTS`, `PIN_LOCKOUT_MINUTES`, `DOCUMENT_STORAGE_ROOT`, `DOCUMENT_SIGNING_SECRET`, `DOCUMENT_MAX_SIZE_BYTES`, and the M07 payment orchestration module's: `PAYMENT_PROVIDER_WEBHOOK_SECRET` (required, min 16 chars — HMAC key for mock-provider webhook signing/verification), `PAYMENT_STALE_PENDING_MINUTES` (default 30 — how long an external payout may sit unresolved before the stale-sweep endpoint flags it). The financial-core module reads no additional secrets beyond `LEDGER_DATABASE_URL` — all other configuration (active currencies, default limits, FX fee/spread/validity constants, payment-provider simulation modes) is static, versioned code or a runtime-editable Mongo document (`ProviderConfig`, via the admin monitoring dashboard), by design for this MVP phase. **M08/M09 add no new environment variables** — the mock SMS gateway's simulation mode and the USSD session engine's own timeouts/constants are, respectively, a runtime-editable Mongo document (`SmsConfig`, same pattern as `ProviderConfig`) and versioned code; see `documentation/14_M08_M09_Provider_Configuration_Requirements.md` for what a real telco/aggregator or SMS-gateway integration would need instead.

**Web** (`apps/web/.env`): `VITE_API_BASE_URL` (only `VITE_`-prefixed vars are ever safe here — they're bundled into public client JS).

**Mobile**: no `.env` loader wired up yet (see Outstanding decisions) — `apps/mobile/.env.example` documents the values needed.

**Never commit a real `.env` file.** `.gitignore` excludes them; staging/production secrets live only in the deployment platform's secrets manager (see `infrastructure/environments/production.env.example`).

## Test results (actually run in this environment)

| Suite | Result |
|---|---|
| `npm run test --workspace=apps/api` | **130/130 passed** (126 + 4 net new this phase — the QA/Security/Production-Readiness audit's IDOR regression test in `financialCore.test.js` + 3 new tests in `tests/performance.loadcheck.test.js`; see `documentation/20_QA_Security_Production_Readiness_Audit.md`) — `financialCore.test.js` (15: wallet M04, family M03 incl. the private-wallet access boundary and shared-wallet permission enforcement, FX M06, admin ledger inspection/maker-checker-gated reversal/reconciliation, **+ the new wallet freeze/unfreeze IDOR regression test**), `payments.test.js` (16), `merchants.test.js` (18), `ussdSms.test.js` (24), `adminOps.test.js` (12), `auth.test.js` (20), `kyc.test.js` (14), `profile.test.js` (6), `health.test.js` (2), `performance.loadcheck.test.js` (3 new: 50 concurrent health checks, 20 concurrent wallet creations, 10 concurrent transfers with exact-balance verification) |
| `npm run test --workspace=packages/financial-core` | **14/14 passed** (13 + 1 net new — a true `Promise.all` race of two `postJournal` calls sharing one idempotency key, closing a real gap where every prior idempotency test only retried sequentially; see `documentation/20_QA_Security_Production_Readiness_Audit.md` §2) — balanced postings, insufficient funds, idempotent replay, idempotency-key conflict, concurrent-debit race, **concurrent-same-idempotency-key race**, reversal, partial refund, holds, exact money/FX-fraction arithmetic (incl. the `0.1+0.2` float trap), append-only enforcement, reconciliation — all against a **real** local PostgreSQL 16 instance, not a fake |
| `npm run lint --workspace=apps/api` | **0 problems** |
| `npm run lint --workspace=packages/financial-core` | **0 problems** |
| `npm run test --workspace=apps/web` | **24/24 passed** (unchanged this phase) — see `documentation/18_Web_PWA_Implementation.md` §8 |
| `npm run test --workspace=packages/shared` | **11/11 passed** (unchanged this phase) |
| `npm run lint --workspace=apps/web` | **0 problems** |
| `npm run build --workspace=apps/web` | **Succeeds** — 239 modules (`react-router-dom` upgraded 6.28.0→7.18.8 this phase, closing a high/moderate dependency advisory; re-verified with lint+test+build+a `vite preview` HTTP smoke test); generates `dist/manifest.webmanifest` + `dist/sw.js`, re-inspected this phase and still precaches only 11 app-shell entries with `/api/**` denylisted at runtime |
| **Full monorepo** `npm test --workspaces --if-present` | **179/179 passed** across all 4 test-bearing workspaces in one combined run (web 24 + api 130 + shared 11 + financial-core 14) |
| **UI/UX redesign regression** | Full monorepo suite rerun after the premium visual redesign pass (web components/pages + Flutter theme/widgets) — **179/179 passed, unchanged from before the redesign** (no test assertion was touched); `npm run build --workspace=apps/web` still succeeds (245 modules); one real pre-existing bug was found and fixed as a side effect (`ink.100`/`ink.200` design tokens were never defined, so every existing `border-ink-100` className had been silently rendering no border since Phase I). See `documentation/21_UI_UX_Redesign.md` |
| **QA/Security/Production-Readiness audit** | Independent audit executed against the live Express app + real ledger Postgres — found and fixed **one critical IDOR vulnerability** (wallet freeze/unfreeze had no ownership check at all), added a true-concurrency idempotency test, triaged 3 dependency vulnerabilities (1 fixed, 1 mitigated, 1 explicitly deferred with reasoning — real MongoDB needed to verify safely), hardened rate limiting, fixed a CI gap (`financial-core`/`shared` suites were never gated in CI), fixed a `docker-compose.yml` boot-blocking bug. Full findings, evidence and a **CONDITIONAL GO** release-readiness verdict against the brief's 5 non-negotiable conditions: `documentation/20_QA_Security_Production_Readiness_Audit.md`. Production-readiness artifacts (deployment, backups, DR, incident runbook, security checklist): `documentation/19_Production_Readiness_Operations.md` |
| OpenAPI spec (`packages/api-contracts/openapi/openapi.yaml`) | **Parses and loads successfully** — 111 documented paths (90 + 21 new M10/M11 paths: dashboard, customers, approvals, reconciliation, merchant transactions/settlements/balance), served at `/api/docs` |
| API full app boot (`createApp()`) | **Verified** — all 17 router layers (auth/profile/kyc/documents/admin/wallet/family/fx/payments/beneficiaries/notifications/webhooks/merchants/pay/ussd) mount without error, including every new M10/M11 admin + reconciliation route |
| Ledger migrations (`packages/financial-core`) | **Verified against a real local PostgreSQL 16 instance in this environment** — migrations 001-003 applied (`npm run migrate --workspace=packages/financial-core`); unchanged by M08/M09/M10/M11, which never add their own ledger migration (every financial movement, including maker-checker-approved reversals/refunds, posts through the existing, unchanged `postJournal`/hold primitives) |
| `docker compose ... config` | Valid — all 5 services parse correctly; a boot-blocking bug (missing `DOCUMENT_SIGNING_SECRET`/`PAYMENT_PROVIDER_WEBHOOK_SECRET` in the `api` service's `environment:` block) was found and fixed this phase |
| `npm audit --omit=dev` (all 5 workspaces) | Run and triaged this phase — see `documentation/20_QA_Security_Production_Readiness_Audit.md` §7: `react-router-dom` fixed & verified; `zod`'s DoS-class advisory mitigated via explicit `.max()` bounds on the affected request schemas; `mongoose`→`mongodb` critical advisory left open and tracked (major-version bump needs a real MongoDB to verify, which this sandbox doesn't have) |
| CI workflow (`.github/workflows/ci.yml`) | **Parses as valid YAML**; a real gap was found and fixed this phase — `packages/financial-core`'s own 14-test suite and `packages/shared`'s 11-test suite were never actually run in CI (only a migration dry run was); two new jobs (`financial-core`, `shared`) now close this, plus a non-blocking `dependency-audit` job |
| Flutter (`apps/mobile`) | **Not run** — no Flutter/Dart SDK, Android SDK or Xcode in this sandbox (see Outstanding decisions, item 2, and `documentation/17_Mobile_App_Implementation.md` §5/§7 for the full detail on what was tried and why); every new/changed Dart file was instead verified by manual/static review — cross-checking each provider/API-client method signature actually called, each widget constructor's parameters, and each design-token reference against `beelapay_theme.dart` |
| API server full boot (`npm run dev:api`) against a live MongoDB | **Not run end-to-end** — no MongoDB binary/daemon available in this sandbox (network access to MongoDB's binary CDN is blocked here, and no `mongodb` apt package was found); all auth/profile/KYC/wallet/family/FX/payments/admin business logic was instead verified via unit tests against an in-memory model mock with the identical Mongoose call shape (see `apps/api/tests/helpers/fakeCollection.js`), with the ledger itself verified against a real PostgreSQL instance throughout |

## Outstanding decisions

These are genuinely open — not implemented, not guessed at:

1. ~~TDR-001 sign-off~~ — **resolved**: approved (Option B), implemented in `packages/financial-core`; see `documentation/00_Technical_Decision_Record_Ledger_Database.md` and `documentation/11_M03-M06_Financial_Core_Implementation.md`.
2. **Mobile build verification** — this sandbox has no Flutter/Dart SDK, Android SDK or Xcode; `apps/mobile` (now the complete 26-screen customer app, plus hand-authored Android/iOS platform config) must be `flutter pub get` / `flutter create --platforms=ios,android .` (regenerates just the iOS Xcode project — see item 30 and `apps/mobile/ios/README.md`) / `flutter analyze` / `flutter test` / `flutter test integration_test/` / `flutter build apk` / (on a Mac) `flutter build ios` verified on a machine that has the real toolchain before being treated as working code. See `documentation/17_Mobile_App_Implementation.md` §5 for exactly what was tried here and why it's blocked (Dart SDK download is policy-blocked by this sandbox's egress proxy; no Android SDK present; no Xcode on Linux, categorically).
3. **MongoDB full end-to-end boot** — not run here due to sandbox network/package restrictions; verify via `docker compose up` (includes a real `mongo:7` image) on a machine with Docker available, or in CI (the GitHub Actions workflow doesn't yet run a live Mongo integration pass either — only unit tests).
4. **Refresh-token storage in the web app** is currently `localStorage` (XSS-readable) for simplicity — the hardened pattern is an httpOnly/Secure/SameSite cookie issued by the API; flagged in `apps/web/README.md`, not silently shipped as final.
5. **Deployment target** (ECS, Fly.io, Render, etc.) is not chosen, so there's no deploy job in CI yet — only lint/test/build/Docker-build.
6. **Firebase project** for mobile push notifications doesn't exist yet; the code only has the abstraction + a Firebase-backed implementation with no real project credentials.
7. ~~Environment-variable injection strategy for Flutter~~ — **resolved**: `--dart-define=API_BASE_URL=...` (`ApiClient.defaultApiBaseUrl()`), defaulting to the Android-emulator-aware loopback convention when not set.
8. All five external integrations in `packages/api-contracts` / the architecture doc (bank/SSIPSS, MNO/USSD, KYC, FX, billers) remain sandbox/mock by design — real credentials are a business dependency, not an engineering one (see PRD Section 8).
9. **`fakeCollection.js`'s query-operator coverage** (the in-memory Mongoose test double) supports `$ne`/`$in` but not `$gt`/`$gte`/`$lt`/`$lte`; anywhere a service would naturally want a range filter (OTP cooldown, lockout-expiry checks), the comparison is instead done in application code against plain `Date` values — already the case throughout M01/M02 — so this is a documented constraint on the test helper, not a functional gap.
10. **Consent management has no mobile screen yet** — implemented on web only in this phase (`apps/web/src/features/profile/ProfilePage.jsx`); `apps/mobile` exposes profile, PIN, devices and KYC but not consents.
11. ~~`image_picker` (new Flutter dependency for KYC document upload)~~ — **partly resolved this phase**: the required permission strings now exist in both `ios/Runner/Info.plist` (`NSCameraUsageDescription`/`NSPhotoLibraryUsageDescription`) and `android/app/src/main/AndroidManifest.xml` (`CAMERA`/`READ_MEDIA_IMAGES`); the package still cannot be `flutter pub get`-resolved/built here (same root cause as item 2 — no Flutter SDK).
12. **FX spread is captured by rate-shaving, not a separate `CLEARING:FX_SPREAD` ledger leg** — an explicit MVP simplification flagged in `04_Financial_Ledger_Design.md`; the account code already exists in the chart of accounts for a later phase to post an explicit spread leg instead.
13. **The admin ledger console is web-only** this phase — the brief's own WEB/ADMIN split lists admin screens separately from the mobile customer screens, so no Flutter equivalent was built.
14. **The M07 payment/provider integration monitoring dashboard is also web-only** — same WEB/ADMIN split decision as item 13; `apps/mobile` has the customer-facing payments screens only.
15. **No real provider credentials, certification, or regulatory readiness** exist for bank/SSIPSS, MoMo or mGurush payouts — every M07 external rail is a configurable sandbox mock adapter, per explicit brief instruction; connecting a real rail is a business/compliance dependency, not an engineering one.
16. **Push-delivered payment notifications are not wired up** — M07 notifications are an in-app record only (`GET /me/notifications`); the existing Firebase push abstraction from an earlier mobile phase remains a separate, not-yet-connected concern.
17. **No cron/scheduler infrastructure exists** in this sandbox — the M07 stale-pending-payment sweep (`POST /admin/payments/sweep-stale`) is a manually-triggered admin endpoint rather than a background job, consistent with how every other "scheduled" concern in this codebase has been handled so far.
18. **Customer-initiated refund/dispute requests don't exist yet** for ordinary payments — M07 reversal/refund are admin-only, mirroring the M05 scope decision. (M08 merchant payments do have a customer-adjacent request path — the *merchant* can file a refund request, decided by finance/compliance — but there is still no path for the paying *customer* to request one directly.)
19. **No real telco/USSD aggregator or SMS gateway integration** — `*247#`'s session endpoint and the SMS notification adapter are both mock/sandbox, by explicit brief instruction; see `documentation/14_M08_M09_Provider_Configuration_Requirements.md` for exactly what each would need before go-live (short-code/sender-ID registration, aggregator credentials, delivery-receipt webhooks, character/segment limits, etc.).
20. **USSD transacts in SSP only** — no in-session currency-selection menu; a deliberate MVP scope simplification, not an oversight.
21. **The merchant/SMS/USSD admin monitoring views are web-only** — same WEB/ADMIN split decision already made for the M07 payment-monitoring dashboard; `apps/mobile` has the customer-facing merchant QR-scan/pay screen only.
22. **The entire M10/M11 Admin Operations Platform is web-only** — the brief frames it as an "admin portal," consistent with every prior admin surface's WEB/ADMIN split; `apps/mobile` has no admin screens at all.
23. **Maker-checker is scoped to 5 operations, not every admin write** — KYC/KYB decisions, dead-letter recovery, provider-config changes, account-status changes and merchant suspension remain single-step by deliberate scope decision (documented in `documentation/15_M10_Admin_Operations_Access_Control_Implementation.md` §1.2); only operations that directly repost or reverse money already recorded in the ledger are gated.
24. **No separate reporting-export file pipeline** — the audit/reconciliation "reporting exports with role-based access" brief item is satisfied by role-gated JSON read endpoints (`/admin/customers/:userId/audit-history`, `/admin/reconciliation/reports`); an operator's own tooling can export from these, but no dedicated CSV/PDF export endpoint was built, since the brief does not name a specific export file format.
25. **Reconciliation statement import is CSV-upload only** — no live provider/bank statement feed integration exists (or was asked for); see `documentation/16_M11_Reconciliation_Implementation.md` §2.
26. **The IP-address/approval-linkage audit fields were added to the M10-touched route handlers only, not retrofitted onto every M01-M09 audit call site** — a documented scope decision (`documentation/15_M10_Admin_Operations_Access_Control_Implementation.md` §2), not an oversight; `recordAudit()`'s new parameters are optional and backward-compatible with every pre-existing call.
27. **Wallet deposits ("Add/fund money") resolve synchronously**, unlike M07's async external-payout hold/webhook/dead-letter pipeline — a deliberate, documented simplification (a cash-in has no customer funds at risk while awaiting a callback the way a cash-out does); a real bank/mobile-money integration would likely need a webhook-driven async path instead. See `documentation/17_Mobile_App_Implementation.md` §2.
28. **Universal Links (`https://` deep links) are not declared** on either mobile platform — both the Android intent-filter and the iOS associated-domains entitlement are written but commented out/omitted, since neither would verify against `beelapay.africa` without that domain serving `assetlinks.json`/`apple-app-site-association`. The custom `beelapay://` scheme works today without a domain.
29. **Release Android builds are signed with the debug keystore** — `apps/mobile/android/app/debug.keystore` is a real, generated key (not a placeholder file), but it is the debug key, not a production release key; replace `signingConfigs.release` with a real keystore before any Play Store upload.
30. **`apps/mobile/ios/Runner.xcodeproj/project.pbxproj` does not exist** — deliberately not hand-authored, since Xcode's project file cannot be safely hand-typed without Xcode itself to generate/validate it (no toolchain for that exists in this sandbox — see Outstanding decision 2). Every other iOS platform file (`Info.plist`, `Podfile`, `AppDelegate.swift`, entitlements, launch screen, app icons) is already written; see `apps/mobile/ios/README.md` for the one command that regenerates just the project file.
31. **The mobile transaction PIN doubles as the app-unlock PIN** — a documented, deliberate reuse of the one PIN concept the backend exposes (`/auth/pin[/verify]`), not an accidental conflation of two separate features.
32. **`DataTable`'s pagination and search are both client-side** — the backend's list endpoints have no `page`/`cursor` or full-text-search contract to page/search against; fine at current data volumes, and a server-side contract would be a backend-first change. See `documentation/18_Web_PWA_Implementation.md` §9.
33. **Web QR payments are pay-by-reference, not a camera scanner** — the web app has no camera-scan library wired in, mirroring the existing "pay by code" fallback already documented for `merchants.api.js`; the real camera scanner lives in the Flutter mobile app (Phase H). The web flow is the typed-reference complement to it, not a duplicate implementation.
34. **Merchant settlement-currency editing and account closure are not exposed in the web app** — no backend endpoint exists for either (`updateMerchantProfileRequestSchema` only accepts business-profile fields); `MerchantSettingsPage` is an honest read-only summary + document checklist rather than a decorative control with nothing behind it.
35. **No browser push notifications** — the web Notifications screen reads the existing in-app notification record; the Push API / service-worker push was not requested in the brief and was not added.
36. **Two dependency-vulnerability upgrades are deliberately deferred, not silently skipped** — found and triaged during the QA/Security/Production-Readiness audit (`documentation/20_QA_Security_Production_Readiness_Audit.md` §7): `mongoose`'s underlying `mongodb` driver has a critical advisory whose fix is a major-version bump (`mongoose@9`); this sandbox has no real MongoDB to verify a driver-level change against (every API test mocks the Mongoose models), so forcing it blind was judged worse than the advisory itself — this must be done on infrastructure with a real MongoDB before production. `zod`'s high-severity resource-exhaustion advisory has no patched 3.x release (only a breaking 4.x); mitigated instead via explicit `.max()` bounds on every affected request schema (verified, all tests pass), with the v3→v4 migration itself still open and scheduled.
37. **A Docker daemon is not reachable in this sandbox** — `docker compose config` was validated (syntax/resolution, and a real boot-blocking bug it surfaced was fixed — see `documentation/19_Production_Readiness_Operations.md` §1), but an actual `docker build`/`docker compose up` against real MongoDB/Postgres containers has never been executed in this environment. Run one, successfully, before go-live.
38. **No disaster-recovery restore drill has been performed** — there is no deployed database in this sandbox to restore from. See `documentation/19_Production_Readiness_Operations.md` §6 for the documented plan; actually running it against a real environment is a pre-launch requirement, not optional reading.
39. **The Flutter mobile redesign changes (`WalletGradientCard`, `SkeletonBox`/`SkeletonCardList`, `SuccessView`, and the dashboard screen update) are not build-verified** — same root cause as item 2 (no Flutter/Dart SDK in this sandbox). They were written by hand against the existing widget library's own established patterns and checked for balanced braces/parens/brackets, but must be run through `flutter analyze`/`flutter test`/`flutter build` on a machine with the real toolchain before being treated as shipped. See `documentation/21_UI_UX_Redesign.md` §5.

See `documentation/10_M01_M02_Identity_KYC_Implementation.md` for the full
identity/KYC module record, `documentation/11_M03-M06_Financial_Core_Implementation.md`
for the full M03-M06 financial-core record,
`documentation/12_M07_Payment_Orchestration_Implementation.md` for the full
M07 payment-orchestration record,
`documentation/13_M08_M09_Merchant_USSD_SMS_Implementation.md` (plus the
separate `documentation/14_M08_M09_Provider_Configuration_Requirements.md`)
for the full M08/M09 merchant/USSD/SMS record (endpoints, data model, the
USSD session-engine state machine, the corrections made during the phase,
and the complete acceptance-criteria test mapping),
`documentation/15_M10_Admin_Operations_Access_Control_Implementation.md`
for the full M10 admin-operations/access-control/audit/masking record,
`documentation/16_M11_Reconciliation_Implementation.md` for the full M11
reconciliation record, `documentation/17_Mobile_App_Implementation.md`
for the full Flutter mobile application record (all 26 screens, mobile
security, network resilience, deep linking, the Android/iOS platform
configuration, tests, and exactly why/what could not be build-verified in
this environment), and `documentation/18_Web_PWA_Implementation.md` for
the full web Progressive Web App record (every customer/merchant/admin
screen, how the brief's four security constraints are structurally
enforced rather than merely documented, the PWA infrastructure and what
was verified directly from the built service worker, and the full
monorepo test results), `documentation/19_Production_Readiness_Operations.md`
for Docker/deployment/CI-CD/environment configuration, database backup
strategy, disaster recovery, logging & monitoring, the incident response
runbook and the pre-production security checklist, and
`documentation/20_QA_Security_Production_Readiness_Audit.md` for the
independent QA/Security/Production-Readiness audit's complete findings
(including the one critical IDOR vulnerability found and fixed), every
test actually executed with its real result, the dependency-vulnerability
triage, and the final release-readiness verdict against the brief's five
non-negotiable release conditions, and `documentation/21_UI_UX_Redesign.md`
for the premium UI/UX redesign pass across the web PWA and the Flutter
mobile app — new design tokens, shared components (premium wallet cards,
skeleton loaders, status badges, zero-dependency charts), every redesigned
screen, and the full regression run confirming no business logic, API
integration or route was changed.

## Design system

Premium international fintech direction: dark navy (`#0B1324` family) + clean white surfaces, emerald/teal accents (`#10B981`/`#14B8A6`), Inter for UI text and a monospace figure style for financial amounts (tabular numerals). Tokens are declared once in `packages/shared/src/design-tokens.js` and consumed by the web Tailwind config; the Flutter theme (`apps/mobile/lib/core/theme/beelapay_theme.dart`) mirrors the same values by hand — update both if the palette changes. Not modeled on any existing banking app's design.
