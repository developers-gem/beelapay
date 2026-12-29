# Beelapay Web

React + Vite + Tailwind customer/merchant web app (PWA). Admin/operations portal is a separate app to be scaffolded when that module is built (see `06_Mobile_Web_Application_Structure.md`).

## What's implemented in this foundations phase

- Design system (Tailwind theme generated from `@beelapay/shared` design tokens — premium navy/emerald fintech direction).
- Routing shell (React Router): `/login`, `/register`, `/` (protected dashboard placeholder).
- Auth flow wired against the live API: register, login, `/me`, access-token-in-memory + refresh-token rotation via an Axios interceptor.
- Reusable, accessible form components (`TextField`, `Button`) with Zod validation shared from `@beelapay/api-contracts` — client and server validate with the *same* schema.
- TanStack Query for server-state (used on the dashboard to fetch the profile).
- PWA manifest/service worker via `vite-plugin-pwa`.

## What's deliberately not implemented yet

Wallet, transfers, merchant, bill-pay screens are nav placeholders only — their backend endpoints don't exist yet (see the API's README and the MVP Functional Spec).

## Local development

```bash
cp .env.example .env
npm install            # from the monorepo root
npm run dev --workspace=apps/web
```

Requires the API running locally (see `apps/api/README.md`) for login/register/dashboard to work end-to-end.

## Testing

```bash
npm run test --workspace=apps/web
```

## Known foundations-phase trade-off (flagged, not hidden)

The refresh token is currently stored in `localStorage` for simplicity. This is readable by any script on the page (XSS risk). The production-hardened pattern — an httpOnly, Secure, SameSite cookie issued by the API — is a short follow-up change to `src/api/client.js` and the API's auth routes, tracked as an outstanding decision in the root README.
