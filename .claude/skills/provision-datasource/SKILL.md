---
name: provision-datasource
description: Add or change a provisioned Grafana data source. Use when the user asks to add/edit a datasource (Prometheus, Loki, Tempo), the Prometheus URL, or register a service in Consul.
---

# Provision a data source

Data sources are versioned files under `provisioning/datasources/` — never created in the UI. `editable: false` keeps them idempotent. Full reference: `docs/provisioning.md`.

## Steps

1. Edit `provisioning/datasources/datasources.yml` (apiVersion 1).
2. Give every datasource a stable `uid` so dashboards and alert rules can reference it by `uid` (the Prometheus datasource is `uid: prometheus`).
3. Prometheus runs on the **host network**, so the URL is always `http://127.0.0.1:9090` — never a `kafka-network` container name.
4. Loki and Tempo blocks stay **commented** with the header comment "activar cuando existan los servicios loki/tempo del stack observability" until those services exist.
5. If the datasource is for a microservice that must also be discoverable, register it in Consul: add `name:port` to `SERVICES` in `../consul/scripts/register-services.sh` and the name to `EXPECTED` in `../consul/scripts/validate.sh` (TCP checks on `127.0.0.1:<port>`).
6. Restart with `make up` (provisioning is read-only at container start) and confirm with `make validate` (checks `/api/datasources`).
