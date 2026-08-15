#!/usr/bin/env bash
# gen-env.sh — Generates .env from Vault (local).
#   Reads secret/grafana/dev (GF_SECURITY_ADMIN_PASSWORD) and writes .env
#   (gitignored, chmod 600) for compose interpolation.
# Usage: make env
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VAULT_DIR="${VAULT_DIR:-$PROJECT_DIR/../vault}"
SECRETS_DIR="$VAULT_DIR/data/secrets"
OUT="$PROJECT_DIR/.env"
VAULT_ENV="${VAULT_ENV:-dev}"

VAULT_ADDR="$(grep -m1 '^VAULT_ADDR=' "$VAULT_DIR/.env" 2>/dev/null | cut -d= -f2- | tr -d '\n\r')"
VAULT_ADDR="${VAULT_ADDR:-https://127.0.0.1:8201}"
export VAULT_SKIP_VERIFY=true

VAULT_TOKEN="$(cat "$SECRETS_DIR/root-token.txt" 2>/dev/null || \
  docker exec prod-vault-1 cat /vault/data/secrets/root-token.txt 2>/dev/null | tr -d '\n\r' || true)"
if [ -z "$VAULT_TOKEN" ]; then
  echo "ERROR: Could not obtain the Vault token. Is it running? (cd ../vault && make up && make unseal)"
  exit 1
fi

if ! curl -sk -m 5 -o /dev/null "$VAULT_ADDR/v1/sys/health"; then
  echo "ERROR: Vault is not reachable at $VAULT_ADDR. Start it with: cd ../vault && make up && make unseal"
  exit 1
fi

echo "=== Reading secrets from Vault ==="
GRAFANA_JSON="$(curl -sk -H "X-Vault-Token: $VAULT_TOKEN" "$VAULT_ADDR/v1/secret/data/grafana/$VAULT_ENV" \
  | python3 -c 'import sys,json; print(json.dumps(json.load(sys.stdin)["data"]["data"]))')"

GF_SECURITY_ADMIN_PASSWORD="$(echo "$GRAFANA_JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin)["GF_SECURITY_ADMIN_PASSWORD"])')"
GF_SECURITY_ADMIN_USER="$(echo "$GRAFANA_JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("GF_SECURITY_ADMIN_USER", "admin"))')"

if [ -z "$GF_SECURITY_ADMIN_PASSWORD" ]; then
  echo "ERROR: Incomplete secrets. Run first: make vault-secrets"
  exit 1
fi

cat > "$OUT" <<EOF
ENVIRONMENT=${VAULT_ENV:-local}

# Grafana
GRAFANA_PORT=${GRAFANA_PORT:-3000}
GF_SECURITY_ADMIN_USER=${GF_SECURITY_ADMIN_USER}
GF_SECURITY_ADMIN_PASSWORD=${GF_SECURITY_ADMIN_PASSWORD}
EOF

chmod 0600 "$OUT"
echo ".env generated from Vault ($VAULT_ENV). Source: secret/grafana/$VAULT_ENV"
