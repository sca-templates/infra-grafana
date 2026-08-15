<!-- SPDX-License-Identifier: MIT -->

# Grafana Service Guide

Central visualization and alerting for the local `aws/` stack — dashboards,
alert rules and data sources provisioned from versioned files, backed by the
Prometheus TSDB.

- This note: `docs/architecture.md` — topology, networking and provisioning.
- Operator handbook (entry point): `README.md` — commands, stack lifecycle and
  troubleshooting.

## Scope

- Run the Grafana service (`grafana/grafana:11.1.0`) on the **host network**,
  UI bound to loopback `127.0.0.1:3000`.
- Provision by file: Prometheus datasource (`uid: prometheus`), dashboard
  provider `sca-local`, alerting (contact point, notification policy, rules).
- Versioned dashboards: `infra-local`, `ms-auth-local`, `ms-notifications-local`,
  `ms-logging-local`, `ms-ai-local` — PromQL per the KB metric contracts.
- Local integration: secrets from Vault (`secret/grafana/dev`), service
  registration in Consul (`grafana:3000`), orchestration from `aws/Makefile`.
- **Out of scope**: Kong, Loki/Tempo (commented), TLS, LDAP/SAML, multi-tenant
  provisioning, Grafana Cloud.

## Responsibilities and commands

```text
make help          show all targets
make setup         first time: create .env (secrets from Vault)
make all           up + validate
make up            compose up (detached) + wait until healthy
make down          compose down (remove containers, keep volume)
make stop          compose stop
make restart       compose restart
make logs          follow container logs (alias: make logs -f)
make ps            show container status
make validate      shellcheck + compose + health + datasources + dashboards
make clean         stop + remove containers + prune volumes (destructive)
make env           regenerate .env from Vault
make vault-secrets write the Grafana admin password into Vault
```

## Configuration points

- **Env + secrets**: `compose.yml` interpolates `.env` (`gitignored`) with
  `${VAR:-default}` defaults. `scripts/vault-secrets.sh` stores
  `GF_SECURITY_ADMIN_PASSWORD` in Vault `secret/grafana/dev`;
  `scripts/gen-env.sh` writes `.env` (`chmod 600`). `GF_USERS_ALLOW_SIGN_UP=false`.
- **Data sources**: `provisioning/datasources/datasources.yml` — Prometheus at
  `http://127.0.0.1:9090`, `isDefault: true`, `editable: false`; Loki/Tempo
  commented.
- **Dashboards**: `dashboards/*.json` + provider `sca-local`
  (`provisioning/dashboards/dashboards.yml`, refresh 30s, `allowUiUpdates: false`).
- **Alerting**: `provisioning/alerting/` — contact point `sca-local` (loopback
  webhook, no external integration), notification policy (root receiver
  `sca-local`), rules (`infra` active; microservice rules `isPaused` until the
  services exist).

## Networking and ports

- **Host network** (`network_mode: host`), UI on loopback `127.0.0.1:3000`
  (`GRAFANA_PORT` default 3000), `GF_SERVER_ROOT_URL` matches. Host-network
  mode is required because UFW (default deny) drops TCP from Docker bridges to
  host-network services. Prometheus talks to everything via `127.0.0.1:<port>`.
- Datasource URL is `http://127.0.0.1:9090` — never a `kafka-network` container
  name. No `depends_on` across compose files; the root orchestrator orders
  `prometheus-up` before `grafana-up`.
- Consul registers `grafana:3000` (TCP check `127.0.0.1:3000`).

## Monitoring and observability

- Healthcheck: `wget -q -O /dev/null http://127.0.0.1:${GRAFANA_PORT:-3000}/api/health`.
- `/api/health` → `"database": "ok"`; `/api/datasources` lists the Prometheus
  datasource; `/api/search` lists the 5 dashboards under provider `sca-local`.
- Known gaps (informative, no panel errors): Consul exports no telemetry
  (`consul_*` absent, only `up`); Kafka Connect exposes no JMX (`debezium_*`
  absent). Microservice dashboards are populated-empty until the services run.

## Validation

`make validate` (mirrors `.github/workflows/validate.yml` + live checks):

```text
shellcheck scripts/*.sh
docker compose -f compose.yml -p grafana config --quiet
python3 -m json.tool dashboards/*.json
curl http://127.0.0.1:3000/api/health
curl -u admin:"$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/datasources
curl -u admin:"$GF_SECURITY_ADMIN_PASSWORD" http://127.0.0.1:3000/api/search
```

Exit code 0 = pass; must be run and reported before finishing a change.

## Related

- Root orchestrator: `aws/README.md`, `aws/Makefile`.
- Siblings: `prometheus/` (TSDB, scrape config), `consul/` (registration),
  `vault/` (secrets).
- Metric contracts: `node/nest-template/docs/kb/ms-auth.md`,
  `ms-notifications.md`, `ms-logging.md`, `ms-ai.md`.
- Canonical vault note: `04-infrastructure/grafana.md` (sca-docs).
