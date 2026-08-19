# Grafana — Documentation Index

> Grafana is the central visualization and alerting service of the self-hosted stack: dashboards, alert rules and data sources provisioned from versioned files, backed by the central Prometheus TSDB. UI and API on `http://127.0.0.1:3000` (loopback only). Operational content and troubleshooting live in the [README](../README.md); this folder explains how Grafana works.

## Mission

Grafana turns the metrics that Prometheus scrapes from the stack (Vault, Postgres, Redis, Consul, Kafka Connect and the future microservices) into dashboards a human can read and alert rules that watch for problems. Everything is provisioned from files — a datasource, a dashboard or an alert rule only exists if it lives in `provisioning/` or `dashboards/` — so the whole service is reproducible and reviewable as code.

## Docs

| File | What it is |
|---|---|
| [concepts.md](concepts.md) | The vocabulary (datasource, uid, panel, provider, provisioning, alert rule, contact point, policy) |
| [architecture.md](architecture.md) | Topology, networking (host network, UFW), data flow, lifecycle and API endpoints |
| [provisioning.md](provisioning.md) | The "as code" model: files, what each one provisions and how changes are applied |
| [data-sources.md](data-sources.md) | The Prometheus datasource and the metric namespaces behind every dashboard |
| [dashboards.md](dashboards.md) | The 5 dashboards, their panels, the populated-empty semantics and how to add one |
| [alerting.md](alerting.md) | The notification pipeline end to end and what notifications could execute |
| [observability-roadmap.md](observability-roadmap.md) | Ultra-detailed implementation plan for dashboards, alerting, provisioning |

## Reading paths

- **Junior / first contact** — read [concepts.md](concepts.md) first, then [architecture.md](architecture.md), [provisioning.md](provisioning.md), [alerting.md](alerting.md) and [dashboards.md](dashboards.md) in order; finish with the [README](../README.md) for the commands.
- **Developer using the stack** — read [dashboards.md](dashboards.md) and [data-sources.md](data-sources.md) to know what is monitored and how to add a panel; [alerting.md](alerting.md) if you want to know when the stack notifies.
- **Senior or reviewer** — read [architecture.md](architecture.md) and [provisioning.md](provisioning.md) to check the design, then the actual files under `provisioning/` and `dashboards/`.
- **Any AI agent** — this index plus the pointed files are the complete, self-contained picture of the stack; every fact here is verifiable against the repo files.

## Related

- Component README: [../README.md](../README.md)
- Vault note (canonical): [04-infrastructure/grafana.md (sca-docs)](https://github.com/sca-templates/sca-docs/blob/main/04-infrastructure/grafana.md)
