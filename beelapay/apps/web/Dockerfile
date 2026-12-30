# Beelapay web app — multi-stage Dockerfile (build static assets, serve via nginx)
# Build context must be the monorepo root:
#   docker build -f apps/web/Dockerfile -t beelapay-web .

FROM node:22-alpine AS build
WORKDIR /repo
COPY package.json package-lock.json ./
COPY apps/api/package.json apps/api/
COPY apps/web/package.json apps/web/
COPY apps/website/package.json apps/website/
COPY packages/shared/package.json packages/shared/
COPY packages/api-contracts/package.json packages/api-contracts/
COPY packages/financial-core/package.json packages/financial-core/
RUN npm ci --workspace=apps/web --workspace=packages/shared --workspace=packages/api-contracts
COPY packages/ packages/
COPY apps/web/ apps/web/
WORKDIR /repo/apps/web
ARG VITE_API_BASE_URL=http://localhost:4000/api/v1
ENV VITE_API_BASE_URL=$VITE_API_BASE_URL
RUN npm run build

FROM nginx:1.27-alpine AS runtime
COPY apps/web/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /repo/apps/web/dist /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD wget -q -O- http://127.0.0.1/ || exit 1
