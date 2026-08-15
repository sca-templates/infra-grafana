---
name: add-dashboard
description: Add or change a versioned Grafana dashboard. Use when the user asks to create or edit a dashboard, a PromQL panel, or a dashboard JSON under dashboards/.
---

# Add or edit a dashboard

Dashboards are versioned JSON files under `dashboards/{service}-local.json`, loaded by the `sca-local` provider (`provisioning/dashboards/dashboards.yml`). Never create dashboards by hand in the UI without exporting the JSON. Full reference: `docs/dashboards.md`.

## Steps

1. Use `{service}-local.json` naming (`infra-local`, `ms-auth-local`, …) and a stable `uid` matching the file base name.
2. Panels query the Prometheus datasource by `uid: prometheus` (`"datasource": {"type": "prometheus", "uid": "prometheus"}`).
3. Use the exact PromQL metric contracts from the KB docs (`node/nest-template/docs/kb/ms-*.md`) for microservice dashboards — e.g. Notifications metric names in `ms-notifications.md` §16.1 are canonical. Infra metrics are the live Prometheus series (`vault_*`, `pg_stat_*`, `redis_*`, `prometheus_tsdb_*`).
4. Microservice dashboards stay populated-empty: panels reference real series so they render "No data" without panel errors once the service exists.
5. Validate the JSON: `python3 -m json.tool dashboards/<file>.json`.
6. Reload: the provider refreshes every 30s (`updateIntervalSeconds: 30`); no Grafana restart needed. Verify in the UI or via `curl -u admin:… http://127.0.0.1:3000/api/search`.
