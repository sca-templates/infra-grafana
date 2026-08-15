# Grafana — Provisioning (as code)

> Everything in this Grafana is provisioned from versioned files under `provisioning/` and `dashboards/` — nothing is created by hand in the UI. This note explains each file, what it provisions and how a change reaches the running container.

## The model

Grafana's file-based provisioning is enabled by mounting `./provisioning` (read-only) into `/etc/grafana/provisioning` and `./dashboards` (read-only) into `/var/lib/grafana/dashboards`. The container reads these directories at startup, and the dashboard provider also reloads every 30s, so dashboards are the only resources that update without a restart.

## File layout

| File | What it provisions | Applied when |
|---|---|---|
| `provisioning/datasources/datasources.yml` | The Prometheus datasource (`uid: prometheus`) | Container start |
| `provisioning/dashboards/dashboards.yml` | The `sca-local` dashboard provider | Container start |
| `dashboards/*.json` | The 5 versioned dashboards | Within 30s (provider reload) |
| `provisioning/alerting/contactpoints.yml` | The `sca-local` contact point | Container start |
| `provisioning/alerting/policies.yml` | The root notification policy | Container start |
| `provisioning/alerting/rules.yml` | The rule groups `infra` and `microservices` | Container start |

## Data sources

`provisioning/datasources/datasources.yml` defines a single active datasource: Prometheus at `http://127.0.0.1:9090` with `access: proxy`, `isDefault: true` and `editable: false`. The URL is always the host-network loopback address — never a `kafka-network` container name. Loki and Tempo blocks stay commented under the header "activar cuando existan los servicios loki/tempo del stack observability" until those services exist.

## Dashboards

`provisioning/dashboards/dashboards.yml` defines the provider `sca-local`: type `file`, `orgId: 1`, refresh every 30s (`updateIntervalSeconds: 30`), `allowUiUpdates: false` (UI edits are not persisted) and `disableDeletion: true`. The provider reads `/var/lib/grafana/dashboards` (the bind-mounted `./dashboards` directory) with `foldersFromFilesStructure: false`, so all dashboards land in the single `sca-local` folder.

### Changing a dashboard

1. Edit `dashboards/{service}-local.json` (see [dashboards.md](dashboards.md) for the rules).
2. Validate the JSON: `python3 -m json.tool dashboards/<file>.json`.
3. Wait up to 30s for the provider reload, then verify via `make validate` or `/api/search`.

No Grafana restart is needed for dashboards.

## Alerting

`provisioning/alerting/` contains the three alerting resources: `contactpoints.yml` (webhook `sca-local`), `policies.yml` (single root policy, receiver `sca-local`) and `rules.yml` (the `infra` group active, the `microservices` group `isPaused`). The policy tree is a single resource: do not add policies outside this file, provisioning would overwrite them. Alerting changes are applied at container start — after editing, run `make up`.

## Restart and apply

```text
make setup     → write Vault secret + .env (first time)
make up        → compose up; reads the provisioning files; waits for /api/health
make validate  → verifies compose, JSON, /api/health, datasources and dashboards
```

## Pointers

- [concepts.md](concepts.md) — the vocabulary used here.
- [dashboards.md](dashboards.md) — the dashboards themselves.
- [alerting.md](alerting.md) — the notification pipeline.
- [README.md](../README.md) — commands and troubleshooting.

## Status

Active — provisioning is the only way resources enter this Grafana.
