# Grafana — Architecture

> Central visualization and alerting for the local `aws/` stack, backed by the Prometheus TSDB. UI on `127.0.0.1:3000` (loopback only).

## Overview

The Grafana stack is a Docker Compose deployment inside `aws/grafana/`, started
locally with `make up` / `make all` and wired into the root `aws/` orchestrator
(`make grafana-up`, after `prometheus-up`). Everything — data sources,
dashboards and alert rules — is provisioned from versioned files, never created
by hand in the UI.

## Components

| Container | Image                 | Host port     | Network                | Purpose                                 |
| --------- | --------------------- | ------------- | ---------------------- | --------------------------------------- |
| grafana   | `grafana/grafana:11.1.0` | `127.0.0.1:3000` | host network (loopback) | Dashboards, alerting, data source proxy |

The `grafana_data` named volume keeps `/var/lib/grafana` (SQLite + plugin
state); the provisioning and dashboards directories are mounted read-only.

## Data flow

```mermaid
flowchart LR
  G[grafana]
  P[prometheus]
  E[exporters]
  MS[Microservices 9101-9104]

  G -- "datasource http://127.0.0.1:9090" --> P
  P --> E
  P -.-> MS
```

Grafana reads all series through the single Prometheus datasource. The
microservice jobs stay commented in `prometheus/prometheus.yml` until the
services exist; their dashboards render "No data" with no panel errors.

## Networking

- **Grafana runs on the host network** (`network_mode: host`) and binds its UI
  to loopback only (`GF_SERVER_HTTP_ADDR=127.0.0.1`, `GF_SERVER_HTTP_PORT=3000`,
  `GF_SERVER_ROOT_URL=http://127.0.0.1:3000`). Host-network mode is required
  because the host firewall (UFW, default deny) drops TCP from Docker bridges
  to host-network services; like Prometheus, it talks to everything via
  `127.0.0.1:<port>`. Nothing is exposed on the LAN.
- The Prometheus datasource URL is therefore `http://127.0.0.1:9090` — never a
  `kafka-network` container name.
- There is no `depends_on` across compose files; the root orchestrator
  guarantees the order (`prometheus-up` before `grafana-up`).

## Provisioning (as code)

- **`provisioning/datasources/datasources.yml`** — Prometheus
  (`uid: prometheus`, `isDefault: true`, `httpMethod: POST`, `editable: false`).
  Loki and Tempo blocks stay commented ("activar cuando existan los servicios
  loki/tempo del stack observability") until those services exist.
- **`provisioning/dashboards/dashboards.yml`** — provider `sca-local` loading
  `dashboards/*.json` from `/var/lib/grafana/dashboards`, refresh every 30s,
  `allowUiUpdates: false`.
- **`provisioning/alerting/`** — Grafana Alerting provisioned by file:
  contact points (`sca-local`), notification policy and alert rules. Infra
  rules are active; rules depending on microservice metrics are `isPaused`.
- **`dashboards/{service}-local.json`** — versioned dashboards
  (`infra-local`, `ms-auth-local`, `ms-notifications-local`,
  `ms-logging-local`, `ms-ai-local`), each with a stable `uid` and PromQL
  queries per the metric contracts in the KB docs
  (`node/nest-template/docs/kb/ms-*.md`).

## Configuration and secrets

- `GF_SECURITY_ADMIN_PASSWORD` comes from Vault `secret/grafana/dev` and is
  written into `.env` (gitignored, `chmod 600`) by `scripts/gen-env.sh`.
- Compose interpolates `.env` values with `${VAR:-default}` defaults so
  `docker compose config` passes in CI without real secrets.
- `GF_USERS_ALLOW_SIGN_UP=false`, user `admin`.

## Service registration

Consul registers `grafana:3000` with a TCP check on `127.0.0.1:3000`
(`consul/scripts/register-services.sh`) and validates it in
`consul/scripts/validate.sh`.

## Related

- [data-sources.md](data-sources.md) — provisioned data sources and metric namespaces.
- [README.md](../README.md) — commands, stack lifecycle and troubleshooting.
- Vault note: [04-infrastructure/grafana.md (sca-docs)](https://github.com/sca-node-template/sca-docs/blob/main/04-infrastructure/grafana.md).
