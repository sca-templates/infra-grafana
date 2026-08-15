# Grafana — Architecture

> Central visualization and alerting for the local `aws/` stack, backed by the Prometheus TSDB. UI on `127.0.0.1:3000` (loopback only).

## Overview

The Grafana stack is a Docker Compose deployment inside `aws/grafana/`, started locally with `make up` / `make all` and wired into the root `aws/` orchestrator (`make grafana-up`, after `prometheus-up`). Everything — data sources, dashboards and alert rules — is provisioned from versioned files, never created by hand in the UI. The full model of those files is documented in [provisioning.md](provisioning.md).

## Components

| Container | Image | Host port | Network | Purpose |
|---|---|---|---|---|
| grafana | `grafana/grafana:11.1.0` | `127.0.0.1:3000` | host network (loopback) | Dashboards, alerting, data source proxy |

The `grafana_data` named volume keeps `/var/lib/grafana` (SQLite + plugin state); the provisioning and dashboards directories are mounted read-only from `./provisioning` and `./dashboards`.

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

Grafana reads all series through the single Prometheus datasource. The microservice jobs stay commented in `prometheus/prometheus.yml` until the services exist; their dashboards render "No data" with no panel errors (see [dashboards.md](dashboards.md)).

## Networking

Grafana runs on the host network (`network_mode: host`) and binds its UI to loopback only (`GF_SERVER_HTTP_ADDR=127.0.0.1`, `GF_SERVER_HTTP_PORT=${GRAFANA_PORT:-3000}`, `GF_SERVER_ROOT_URL=http://127.0.0.1:${GRAFANA_PORT:-3000}`). Host-network mode is required because the host firewall (UFW, default deny) drops TCP from Docker bridges to host-network services; like Prometheus, Grafana talks to everything via `127.0.0.1:<port>`. Nothing is exposed on the LAN.

The Prometheus datasource URL is therefore `http://127.0.0.1:9090` — never a `kafka-network` container name. There is no `depends_on` across compose files; the root orchestrator guarantees the order (`prometheus-up` before `grafana-up`).

## Provisioning (as code)

Datasources, dashboards and alerting are provisioned by file and detailed in [provisioning.md](provisioning.md): `provisioning/datasources/datasources.yml` (Prometheus, `uid: prometheus`, `isDefault`, `editable: false`), `provisioning/dashboards/dashboards.yml` (provider `sca-local`, refresh 30s, `allowUiUpdates: false`), `provisioning/alerting/` (contact point, policy, rules) and `dashboards/{service}-local.json` (the 5 versioned dashboards with PromQL per the KB metric contracts).

## Configuration and secrets

`GF_SECURITY_ADMIN_PASSWORD` comes from Vault `secret/grafana/dev` and is written into `.env` (gitignored, `chmod 600`) by `scripts/gen-env.sh`. Compose interpolates `.env` values with `${VAR:-default}` defaults so `docker compose config` passes in CI without real secrets. `GF_USERS_ALLOW_SIGN_UP=false`, user `admin`.

## API endpoints

| Endpoint | What it confirms |
|---|---|
| `GET /api/health` | `"database": "ok"` — the container is healthy |
| `GET /api/datasources` | Lists the provisioned Prometheus datasource (basic auth) |
| `GET /api/search` | Lists the 5 dashboards under the `sca-local` folder |
| `GET /api/v1/provisioning/alert-rules` | Lists the provisioned alert rules |

## Lifecycle

`make all` runs `setup` (Vault secret + `.env`) then `up` (compose up + wait for `/api/health`). The provisioning files are read at container start; dashboards additionally reload every 30s. `make validate` verifies shellcheck, compose config, dashboard JSON, `/api/health`, the datasource and the dashboards. See the [README](../README.md) for the full command list.

## Service registration

Consul registers `grafana:3000` with a TCP check on `127.0.0.1:3000` (`consul/scripts/register-services.sh`) and validates it in `consul/scripts/validate.sh`.

## Pointers

- [concepts.md](concepts.md) — the vocabulary used throughout.
- [provisioning.md](provisioning.md) — how the as-code files are applied.
- [data-sources.md](data-sources.md) — datasources and metric namespaces.
- [dashboards.md](dashboards.md) — the provisioned dashboards.
- [alerting.md](alerting.md) — the notification pipeline.
- [README.md](../README.md) — commands, stack lifecycle and troubleshooting.
- Vault note: [04-infrastructure/grafana.md (sca-docs)](https://github.com/sca-node-template/sca-docs/blob/main/04-infrastructure/grafana.md).

## Status

Active — Grafana 11.1.0 runs as part of the local stack, provisioned entirely from versioned files.
