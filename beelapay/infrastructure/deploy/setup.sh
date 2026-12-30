#!/bin/sh
# Writes .env with your addresses and new random secrets. Never overwrites an existing one.
#   ./setup.sh example.com
set -eu
cd "$(dirname "$0")"

domain="${1:-}"
[ -n "$domain" ] || { echo "Usage: ./setup.sh example.com" >&2; exit 1; }
[ ! -e .env ] || { echo ".env already exists. Edit it instead: new secrets would lock you out of your data." >&2; exit 1; }

secret() { openssl rand -hex 32; }
umask 077

cat > .env <<EOF
# The three addresses. Each needs a DNS record pointing at this server.
SITE_DOMAIN=$domain
APP_DOMAIN=app.$domain
API_DOMAIN=api.$domain

# Gets HTTPS certificates automatically. Empty it if nginx already uses ports 80 and 443.
COMPOSE_PROFILES=https

# Demo settings. Before real customers use it: NODE_ENV=production, and both of the others false.
NODE_ENV=staging
SHOW_SIGNUP_CODES=true
SAMPLE_PROVIDER_CHARGES=true

# Website. true replaces "early access" with "Open an account".
LAUNCHED=false
SUPPORT_EMAIL=info@beelagroup.com
SUPPORT_PHONE=

# Secrets. Keep a private copy: the database password can't be changed here later.
POSTGRES_PASSWORD=$(secret)
JWT_ACCESS_SECRET=$(secret)
JWT_REFRESH_SECRET=$(secret)
DOCUMENT_SIGNING_SECRET=$(secret)
PAYMENT_PROVIDER_WEBHOOK_SECRET=$(secret)
CARD_ISSUER_WEBHOOK_SECRET=$(secret)
EOF
echo "Created .env for $domain, app.$domain and api.$domain."
