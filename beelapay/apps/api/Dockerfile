# Beelapay API — multi-stage Dockerfile
# Build context must be the monorepo root, e.g.:
#   docker build -f apps/api/Dockerfile -t beelapay-api .

FROM node:20-alpine AS base
WORKDIR /repo

# Install workspace dependencies (api + its workspace deps only, via npm
# workspaces filtering would be ideal in a larger repo; foundations-phase
# simplicity: install the whole workspace).
COPY package.json package-lock.json* ./
COPY apps/api/package.json apps/api/package.json
COPY packages/shared/package.json packages/shared/package.json
COPY packages/api-contracts/package.json packages/api-contracts/package.json
COPY packages/financial-core/package.json packages/financial-core/package.json
RUN npm install --omit=dev --workspaces --if-present

FROM base AS runtime
WORKDIR /repo
COPY packages/ packages/
COPY apps/api/ apps/api/

ENV NODE_ENV=production
WORKDIR /repo/apps/api
EXPOSE 4000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://localhost:4000/api/v1/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "src/server.js"]
