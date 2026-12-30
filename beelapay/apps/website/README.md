# BeelaPay website

The public website: React pages turned into static HTML at build time, so they
load fast and search engines can read them.

```bash
npm run dev:website      # from the repo root: http://localhost:5174
npm run build:website    # writes apps/website/dist
```

- **Pages** are in `src/pages`. `src/routes.jsx` lists each one with its search
  title and description; the build and the sitemap use that list.
- **Settings** are in `.env.example`. They are fixed at build time.
- **Launch day:** build with `VITE_LAUNCHED=true`. "Get early access" becomes
  "Open an account" and the not-open-yet wording goes away.
- **Contact form** posts to `POST /api/v1/enquiries`. Set the API's
  `WEBSITE_ORIGIN` to this site's address or browsers will block it. Messages
  appear in the web app under Admin → Website enquiries (support and admin).
- **\*247# demo** (`src/components/ussdDemo.js`) runs in the page. Keep its
  wording in step with `apps/api/src/modules/ussd/ussdFlows.js`.

Before launch: replace the draft privacy and terms pages with approved text,
confirm the prices on the fees page, and set the support phone.
