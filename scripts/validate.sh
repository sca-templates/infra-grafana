#!/usr/bin/env bash
# validate.sh — Static + runtime validation of the Grafana stack.
#   Mirrors .github/workflows/validate.yml plus live checks against the
#   running container: /api/health, the Prometheus datasource and the 5
#   provisioned dashboards (basic auth, admin password from .env).
# Usage: make validate
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

GRAFANA_URL="${GRAFANA_URL:-http://127.0.0.1:3000}"
ADMIN_USER="${GF_SECURITY_ADMIN_USER:-admin}"
ADMIN_PASSWORD="$(grep -m1 '^GF_SECURITY_ADMIN_PASSWORD=' .env 2>/dev/null | cut -d= -f2- | tr -d '\n\r' || true)"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-admin}"

EXPECTED_DASHBOARDS=(infra-local ms-auth-local ms-notifications-local ms-logging-local ms-ai-local)

FAIL=0

section() { echo; echo "=== $1 ==="; }
ok() { echo "  [OK] $1"; }
fail() { echo "  [FAIL] $1"; FAIL=1; }

section "1. Shellcheck"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck scripts/*.sh && ok 'scripts/*.sh'
else
  echo "  [SKIP] shellcheck not installed"
fi

section "2. Docker Compose config"
docker compose -f compose.yml -p grafana config --quiet
ok 'compose.yml is valid'

section "3. Dashboard JSON"
for f in dashboards/*.json; do
  python3 -m json.tool "$f" > /dev/null && ok "$f"
done

section "4. Grafana health"
if curl -sf "$GRAFANA_URL/api/health" >/dev/null 2>&1; then
  ok 'GET /api/health'
else
  fail 'grafana not reachable (run: make up)'
fi

section "5. Datasources"
DS_JSON="$(curl -sf -u "$ADMIN_USER:$ADMIN_PASSWORD" "$GRAFANA_URL/api/datasources" 2>/dev/null || true)"
if echo "$DS_JSON" | grep -q '"name":"Prometheus"'; then
  ok 'Prometheus datasource provisioned'
else
  fail 'Prometheus datasource not found in /api/datasources'
fi

section "6. Dashboards (provider sca-local)"
SEARCH_JSON="$(curl -sf -u "$ADMIN_USER:$ADMIN_PASSWORD" "$GRAFANA_URL/api/search" 2>/dev/null || true)"
for uid in "${EXPECTED_DASHBOARDS[@]}"; do
  if echo "$SEARCH_JSON" | grep -q "\"uid\":\"$uid\""; then
    ok "dashboard $uid"
  else
    fail "dashboard $uid not found in /api/search"
  fi
done

if [ "$FAIL" -eq 0 ]; then
  echo
  echo '=== ALL CHECKS PASSED ==='
else
  echo
  echo '=== SOME CHECKS FAILED ==='
  exit 1
fi
