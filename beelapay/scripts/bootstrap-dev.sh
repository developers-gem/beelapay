#!/usr/bin/env bash
# One-shot local development bootstrap:
#   1. Copies each app's .env.example to .env (skips if .env already exists).
#   2. Installs all workspace dependencies.
#   3. Prints the next manual steps (starting Docker services + migrations),
#      since those require Docker/Postgres/Mongo to actually be running.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

for app in apps/api apps/web apps/website apps/mobile; do
  if [ -f "$app/.env.example" ] && [ ! -f "$app/.env" ]; then
    cp "$app/.env.example" "$app/.env"
    echo "Created $app/.env from .env.example"
  fi
done

echo "Installing workspace dependencies (npm workspaces: apps/web, apps/api, packages/*)..."
npm install

cat <<'EOF'

Next steps:
  1. Start local services:
     docker compose -f infrastructure/docker/docker-compose.yml up -d mongodb postgres-ledger
  2. Apply ledger migrations:
     npm run migrate:ledger
  3. Start the API:
     npm run dev:api
  4. Start the web app (separate terminal):
     npm run dev:web
     npm run dev:website   # public website, http://localhost:5174
  5. (Flutter) apps/mobile requires the Flutter SDK installed locally —
     see apps/mobile/README.md for its own setup and verification status.
EOF
