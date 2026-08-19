# Observability Roadmap — Grafana

> Ultra-detailed implementation plan for Grafana dashboards, alerting, and documentation.

## Dashboards

### Stack Overview

- [ ] Create `stack-overview.json` — architecture health, node graph, cross-service metrics
- [ ] Row 1 — Architecture Health: stat panels per service (`vault_core_active`, `pg_up`, `redis_up`, `up{job="kafka-connect"}`, `up{job="consul"}`, `up{job="prometheus"}`)
- [ ] Row 2 — Service Map: node graph panel showing services and scrape connections
- [ ] Row 3 — Cross-Service Metrics: timeseries panels comparing QA vs prod

### Per-service dashboards

- [x] `vault.json` — cluster status, requests, secrets, audit, resources
- [x] `postgres.json` — connections, transactions, performance, storage
- [x] `redis.json` — memory, cache performance, commands, persistence
- [x] `kafka.json` — broker, Kafka Connect, Debezium CDC, topics
- [ ] `consul.json` — health (minimal — telemetry gap)
- [x] `prometheus.json` — TSDB, scrape performance, alerting

### Microservice dashboards (blocked)

- [ ] `ms-auth.json` — blocked until ms-auth service exists
- [ ] `ms-notifications.json` — blocked until ms-notifications service exists
- [ ] `ms-logging.json` — blocked until ms-logging service exists
- [ ] `ms-ai.json` — blocked until ms-ai service exists

## Alerting

### Contact points

- [x] `sca-local` webhook configured — `http://127.0.0.1:9/sca-local` (discard port)

### Notification policies

- [x] Root notification policy — receiver: `sca-local`, grouping by `grafana_folder + alertname`

### Rule groups

- [x] `infra` group — active, interval: 1m
- [x] `infra-targets-down` — `up == 0` for 2m, severity: warning
- [ ] `vault_leader_changed` — `increase(vault_core_leader_changes_total[1h]) > 0`, severity: warning
- [ ] `vault_request_errors` — `rate(vault_core_handle_request_count{code!="200"}[5m]) > 0.1`, severity: warning
- [ ] `postgres_down` — `pg_up == 0`, severity: critical
- [ ] `postgres_deadlocks` — `sum(pg_stat_database_deadlocks) > 0`, severity: warning
- [ ] `postgres_rollbacks_high` — rollback ratio > 5%, severity: warning
- [ ] `redis_down` — `redis_up == 0`, severity: critical
- [ ] `redis_evictions` — `rate(redis_evicted_keys_total[5m]) > 0`, severity: warning
- [ ] `redis_hit_ratio_low` — hit ratio < 90%, severity: warning
- [ ] `kafka_connect_down` — `up{job="kafka-connect"} == 0`, severity: critical
- [ ] `kafka_connector_failed` — `debezium_connector_status != 1`, severity: critical
- [ ] `prometheus_scrape_slow` — `prometheus_scrape_duration_seconds > 10`, severity: warning

## Provisioning

### Data sources

- [x] Prometheus datasource — `uid: prometheus`, `isDefault: true`, `editable: false`
- [ ] Loki datasource (commented) — activate when Loki exists
- [ ] Tempo datasource (commented) — activate when Tempo exists

### Dashboard provider

- [x] `sca-local` provider — file-based, refresh 30s, `allowUiUpdates: false`

### Alerting

- [x] Contact point provisioned — `provisioning/alerting/contactpoints.yml`
- [x] Notification policy provisioned — `provisioning/alerting/policies.yml`
- [x] Rules provisioned — `provisioning/alerting/rules.yml`

## Secrets flow

- [x] `scripts/vault-secrets.sh` — registers AppRole, writes password to Vault
- [x] `scripts/gen-env.sh` — reads from Vault, generates `.env`
- [x] Compose interpolates `.env` values

## Documentation

### Vault notes (sca-docs)

- [x] `04-infrastructure/grafana.md` — Dashboard list updated
- [x] `04-infrastructure/observability.md` — Grafana entry in coverage table
- [x] `04-infrastructure/grafana.md` — Observability roadmap added

### Component docs (this repo)

- [ ] `docs/dashboards.md` — Update with new dashboard list
- [ ] `docs/alerting.md` — Update with new alert rules
- [ ] `docs/architecture.md` — Update provisioning section

### README updates

- [ ] `README.md` — Update dashboard table, add new alert rules
