# Grafana — Dashboards

> The five versioned dashboards of the stack, their panels and the rules to add or change one. Every dashboard lives in `dashboards/{service}-local.json`, is loaded by the provider `sca-local` and queries the Prometheus datasource by `uid: prometheus`.

## The dashboards

| Dashboard | UID | Folder | Content |
|---|---|---|---|
| `infra-local` | `infra-local` | `sca-local` | Live infra series: Vault, Postgres, Redis, Prometheus self-scrape |
| `ms-auth-local` | `ms-auth-local` | `sca-local` | Auth metrics per `ms-auth.md` §14 |
| `ms-notifications-local` | `ms-notifications-local` | `sca-local` | Notifications per `ms-notifications.md` §16.1 |
| `ms-logging-local` | `ms-logging-local` | `sca-local` | Logging pipeline per `ms-logging.md` §12 |
| `ms-ai-local` | `ms-ai-local` | `sca-local` | AI agents per `ms-ai.md` §10 (`service` + `agent`) |

## infra-local

`infra-local` uses **live, verified** Prometheus series from the running stack. Its panels are grouped in four rows:

| Row | Panels |
|---|---|
| Vault | Vault active, Vault leader (state), Vault raft peers, Vault requests |
| Postgres | Postgres up, Active connections, Commits (xact_commit) |
| Redis | Redis connected clients, Redis memory (used vs max), Redis commands |
| Prometheus | TSDB head samples appended, Scraped targets up, Targets down |

Known gaps (informative, no panel errors): Consul exports no telemetry so `consul_*` panels are absent (only `up`); Kafka Connect exposes no JMX without `JMXPORT=8778` so `debezium_*` panels are absent. Both are documented in [data-sources.md](data-sources.md).

## Microservice dashboards (populated-empty)

The microservice dashboards follow the canonical PromQL contracts in the KB docs (`node/nest-template/docs/kb/ms-*.md`) and reference real series names, so they render **"No data"** without panel errors — by design — until the service exists and its scrape job is enabled in `prometheus/prometheus.yml`. See [data-sources.md](data-sources.md) for the exact namespaces.

## Adding or changing a dashboard

1. Use `{service}-local.json` naming and a stable `uid` equal to the file base name.
2. Panels query Prometheus by `uid: prometheus` (`"datasource": {"type": "prometheus", "uid": "prometheus"}`).
3. Microservice panels use the exact metric names from the KB contracts; infra panels use the live series (`vault_*`, `pg_stat_*`, `redis_*`, `prometheus_tsdb_*`).
4. Validate the JSON: `python3 -m json.tool dashboards/<file>.json`.
5. Reload: the provider refreshes every 30s — no restart. Verify via `curl -u admin:… http://127.0.0.1:3000/api/search` or `make validate`.

## Pointers

- [data-sources.md](data-sources.md) — the metric namespaces behind each dashboard.
- [provisioning.md](provisioning.md) — the provider and the reload model.
- [concepts.md](concepts.md) — dashboard, panel, provider, folder.
- [README.md](../README.md) — commands and troubleshooting.

## Status

Active — all five dashboards are provisioned and listed under the `sca-local` folder.
