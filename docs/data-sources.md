# Grafana — Data Sources and Metric Namespaces

> What Grafana can query and where each dashboard gets its series. Everything comes from the single Prometheus datasource (`uid: prometheus`, `http://127.0.0.1:9090`).

## Provisioned data sources

| Datasource | URL | UID | Status |
|---|---|---|---|
| Prometheus | `http://127.0.0.1:9090` | `prometheus` | Active (`isDefault: true`) |
| Loki | `http://127.0.0.1:3100` | `loki` | **Commented** — no Loki service yet |
| Tempo | `http://127.0.0.1:3200` | `tempo` | **Commented** — no Tempo service yet |

`provisioning/datasources/datasources.yml` sets `editable: false` and stable `uid`s so dashboards and alert rules can reference datasources by `uid`. The datasource is used in `proxy` mode: the browser talks to Grafana, Grafana forwards the query to Prometheus. See [concepts.md](concepts.md) for the terms and [provisioning.md](provisioning.md) for how the file is applied.

## Metric namespaces by dashboard

Infra dashboards use **live, verified** Prometheus series from the running stack; microservice dashboards follow the **canonical contracts** in the KB docs and stay populated-empty until the services exist.

| Dashboard | Series namespace | Source |
|---|---|---|
| `infra-local` | `vault_*`, `pg_stat_*`, `redis_*`, `prometheus_tsdb_*` | Live Prometheus targets |
| `ms-auth-local` | `auth_*` (KB `ms-auth.md` §14) | Contract (service not running yet) |
| `ms-notifications-local` | `notifications_*` (KB `ms-notifications.md` §16.1) | Contract (service not running yet) |
| `ms-logging-local` | `logging_*` (KB `ms-logging.md` §12) | Contract (service not running yet) |
| `ms-ai-local` | `ai_*` with labels `service`+`agent` (KB `ms-ai.md` §10) | Contract (service not running yet) |

## Known gaps (informative, not panel errors)

- **Consul** does not export telemetry (the consul agent runs without `telemetry{}`), so `consul_raft_*` / `consul_catalog_*` panels are absent from the infra dashboard — only `up` is used.
- **Kafka Connect** does not expose a JMX port (`JMXPORT=8778` missing on `kafka-connect`), so `debezium_*` panels are absent too. Both gaps are documented in the root `aws/README.md`.
- Microservice jobs (`127.0.0.1:9101`–`9104`) stay commented in `prometheus/prometheus.yml`; their dashboards render "No data" without errors until `make targets` enables them.

## Pointers

- [concepts.md](concepts.md) — datasource, uid, proxy access.
- [provisioning.md](provisioning.md) — how the datasource file is applied.
- [dashboards.md](dashboards.md) — the panels behind each namespace.
- [architecture.md](architecture.md) — topology and networking.
- [README.md](../README.md) — commands and troubleshooting.

## Status

Active — the Prometheus datasource serves every dashboard and alert rule in the stack.
