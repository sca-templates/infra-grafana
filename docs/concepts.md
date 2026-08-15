# Grafana — Concepts

> The vocabulary this repo uses, with the exact meaning in this deployment. Every term below is referenced by the other docs, the provisioning files and the dashboards.

## What Grafana is

Grafana is the central visualization and alerting service of the local `aws/` stack: it reads every metric from the single Prometheus datasource (`uid: prometheus`, `http://127.0.0.1:9090`) and turns it into dashboards and alert rules. The mission, topology and data flow are described in [architecture.md](architecture.md); this note only defines the terms as they are used here.

## Terms

### Datasource

A datasource is a connection to a data backend. This deployment has exactly one active datasource, Prometheus, defined in `provisioning/datasources/datasources.yml`. Loki and Tempo blocks exist in the file but stay commented until those services exist.

### uid

A stable, unique identifier given to a datasource or dashboard so that dashboards and alert rules can reference it by name instead of by auto-generated ID. The Prometheus datasource is `uid: prometheus`; every dashboard has a `uid` equal to its file base name (for example `infra-local`).

### access: proxy

The datasource is used in `proxy` mode: the browser talks to Grafana and Grafana forwards the query to Prometheus. Grafana is the only client that ever touches `http://127.0.0.1:9090` — the browser never reaches Prometheus directly.

### isDefault

Marks the datasource as the one used automatically when a query does not specify a datasource. Prometheus is `isDefault: true`.

### editable

`editable: false` means the datasource cannot be changed from the UI; it can only be edited in the provisioned file.

### Folder

A folder is a container for dashboards. The provider `sca-local` creates and fills the `sca-local` folder (folder uid `bfv7l124gw7wge`) from the versioned files.

### Dashboard

A dashboard is a collection of panels saved as a versioned JSON file under `dashboards/{service}-local.json`. Dashboards are loaded by the provider; they are never created by hand in the UI (see [provisioning.md](provisioning.md)).

### Panel

A panel is a single visualization inside a dashboard. Each panel queries the Prometheus datasource by `uid: prometheus` with a PromQL expression and renders it as a graph, stat or table.

### Provider

A provider is Grafana's file-based loader for dashboards. The provider `sca-local` (in `provisioning/dashboards/dashboards.yml`) scans `/var/lib/grafana/dashboards` (bind-mounted read-only from `./dashboards`) every 30 seconds and applies any change; `allowUiUpdates: false` and `disableDeletion: true` keep the files canonical.

### Provisioning

Provisioning is Grafana's mechanism to configure datasources, dashboards and alerting from versioned files under `provisioning/` instead of the UI. The files are mounted read-only and applied when the container starts; dashboards are additionally reloaded every 30s by the provider.

### Alert rule

An alert rule is a query plus a threshold that Grafana evaluates every interval (1m in this repo). Each rule has a `for` duration, a `noDataState` and an `execErrState`. The rule moves through the states Normal → Pending → Firing; the alert is not notified until it has been in Pending for the whole `for` period.

### Contact point

A contact point is the destination of a notification. The only provisioned contact point is `sca-local`, a webhook that POSTs to `http://127.0.0.1:9/sca-local` — the discard port, so today notifications are generated but not delivered anywhere (deliberate: no external integration). See [alerting.md](alerting.md).

### Notification policy

A notification policy decides how firing alerts are routed, grouped and how often they are repeated. The single root policy routes everything to the `sca-local` contact point and groups by `grafana_folder` + `alertname` with `group_wait: 30s`, `group_interval: 5m` and `repeat_interval: 4h`.

### isPaused

A paused alert rule stays provisioned but is not evaluated. The four microservice rules are `isPaused: true` because their services do not exist yet; only the `infra` group is active.

### Explore

Explore is the ad-hoc query view of Grafana: pick the Prometheus datasource, write any PromQL expression and see the raw series. Use it to verify a metric before adding it to a dashboard.

### orgId

Grafana's multi-tenant organization ID. This deployment is single-tenant: every provisioned resource uses `orgId: 1`.

## Pointers

- [architecture.md](architecture.md) — topology, networking and data flow.
- [provisioning.md](provisioning.md) — how the as-code files are applied.
- [dashboards.md](dashboards.md) — the provisioned dashboards and their panels.
- [alerting.md](alerting.md) — the notification pipeline end to end.
- [data-sources.md](data-sources.md) — the datasources and metric namespaces.
- [README.md](../README.md) — commands and troubleshooting.

## Status

Active — this glossary reflects the current provisioning of the Grafana 11.1.0 stack.
