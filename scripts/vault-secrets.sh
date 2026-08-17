#!/usr/bin/env bash
# vault-secrets.sh — Registers the grafana service in Vault (AppRole, idempotent)
#   and stores GF_SECURITY_ADMIN_PASSWORD in secret/grafana/dev.
#   The AppRole gets a read-only policy on secret/data/grafana/*. The password
#   is generated (hex, charset-safe) only the first time; it is kept unchanged
#   on subsequent runs so existing UI sessions stay valid.
# Usage: make vault-secrets   (FORCE=1 to regenerate the password)
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VAULT_DIR="${VAULT_DIR:-$PROJECT_DIR/../vault}"
SECRETS_DIR="$VAULT_DIR/data/secrets"
SECRET_LOCAL_DIR="$PROJECT_DIR/.secrets"

VAULT_ADDR="$(grep -m1 '^VAULT_ADDR=' "$VAULT_DIR/.env" 2>/dev/null | cut -d= -f2- | tr -d '\n\r')"
VAULT_ADDR="${VAULT_ADDR:-https://127.0.0.1:8201}"
VAULT_ENV="${VAULT_ENV:-dev}"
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

echo "=== AppRole 'grafana' ==="
ROLE_CODE="$(curl -sk -o /dev/null -w '%{http_code}' -H "X-Vault-Token: $VAULT_TOKEN" "$VAULT_ADDR/v1/auth/approle/role/grafana")"
if [ "$ROLE_CODE" = "404" ]; then
  echo "Registering grafana service in Vault..."
  if [ -x "$VAULT_DIR/scripts/add-service.sh" ]; then
    bash "$VAULT_DIR/scripts/add-service.sh" grafana "" --read-policy "secret/data/grafana/*"
  else
    echo "ERROR: $VAULT_DIR/scripts/add-service.sh not found"
    exit 1
  fi
else
  echo "AppRole grafana already exists. (FORCE=1 to recreate it)"
fi

mkdir -p "$SECRET_LOCAL_DIR"
cp "$SECRETS_DIR/approle-grafana-roleid.txt" "$SECRET_LOCAL_DIR/approle-grafana-roleid.txt"
cp "$SECRETS_DIR/approle-grafana-secretid.txt" "$SECRET_LOCAL_DIR/approle-grafana-secretid.txt"
chmod 0600 "$SECRET_LOCAL_DIR/approle-grafana-roleid.txt" "$SECRET_LOCAL_DIR/approle-grafana-secretid.txt"
echo "AppRole credentials saved to $SECRET_LOCAL_DIR/ (gitignored)"

echo ""
SECRET_PATH="secret/grafana/$VAULT_ENV"
STATUS="$(curl -sk -o /dev/null -w '%{http_code}' -H "X-Vault-Token: $VAULT_TOKEN" "$VAULT_ADDR/v1/secret/metadata/grafana/$VAULT_ENV")"
if [ "$STATUS" != "200" ] || [ "${FORCE:-0}" = "1" ]; then
  PASSWORD="$(openssl rand -hex 12)"
  echo "Writing GF_SECURITY_ADMIN_PASSWORD to $SECRET_PATH..."
  if [ -x "$VAULT_DIR/scripts/write-secrets.sh" ]; then
    bash "$VAULT_DIR/scripts/write-secrets.sh" grafana "GF_SECURITY_ADMIN_PASSWORD=$PASSWORD"
  else
    echo "ERROR: $VAULT_DIR/scripts/write-secrets.sh not found"
    exit 1
  fi
else
  echo "Secret $SECRET_PATH already exists (password kept). FORCE=1 to regenerate it."
fi

echo ""
echo "Next step: make env"
