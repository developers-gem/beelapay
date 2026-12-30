# Beelapay public website — build static pages, serve with nginx.
# Build context must be the monorepo root:
#   docker build -f apps/website/Dockerfile -t beelapay-website .

FROM node:22-alpine AS build
WORKDIR /repo
COPY package.json package-lock.json ./
COPY apps/api/package.json apps/api/
COPY apps/web/package.json apps/web/
COPY apps/website/package.json apps/website/
COPY packages/shared/package.json packages/shared/
COPY packages/api-contracts/package.json packages/api-contracts/
COPY packages/financial-core/package.json packages/financial-core/
RUN npm ci --workspace=apps/website --workspace=packages/shared
COPY packages/shared/ packages/shared/
COPY apps/website/ apps/website/
WORKDIR /repo/apps/website
# The addresses are written into the pages at build time. See .env.example.
ARG VITE_SITE_URL=http://localhost:5174
ARG VITE_APP_URL=http://localhost:5173
ARG VITE_API_BASE_URL=http://localhost:4000/api/v1
ARG VITE_LAUNCHED=false
ARG VITE_SUPPORT_EMAIL=
ARG VITE_SUPPORT_PHONE=
RUN npm run build

FROM nginx:1.27-alpine AS runtime
COPY apps/website/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /repo/apps/website/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD wget -q -O- http://127.0.0.1/ || exit 1
