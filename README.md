# grafana — Central visualization and alerting

Central Grafana for the local `aws/` monorepo — dashboards, alert rules and
data sources provisioned from versioned files, backed by the central
Prometheus TSDB (`prometheus/`). UI and API on `http://127.0.0.1:3000`
(**loopback only**).

| Container | Image                 | Host port        |
| --------- | --------------------- | ---------------- |
| grafana   | `grafana/grafana:11.1.0` | `127.0.0.1:3000` |

Integrates with the sibling projects:

- **Prometheus** (`../prometheus`) — single datasource at `127.0.0.1:9090`
  (`uid: prometheus`).
- **Vault** (`../vault`) — source of the admin password
  (`secret/grafana/dev`, `GF_SECURITY_ADMIN_PASSWORD`).
- **Consul** (`../consul`) — registers `grafana:3000` with a TCP check on
  `127.0.0.1:3000`.

## Quick Start (local)

```bash
# 1. Vault + Prometheus running (once)
cd ../vault && make dev
cd ../prometheus && make up

# 2. All-in-one: Vault secrets + .env + up
cd ../grafana && make all

# 3. Verify
make validate
```

On subsequent starts `make up` is enough.

## Commands

| Command                                                              | Description                                                            |
| -------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| `make setup`                                                         | First time: write Vault secret + `.env` from Vault (idempotent)        |
| `make all`                                                           | `setup` + `up`                                                         |
| `make up`                                                            | Starts the stack and waits for Grafana to become healthy               |
| `make validate`                                                      | shellcheck + compose config + `/api/health` + datasources + dashboards |
| `make vault-secrets`                                                 | Writes the admin password into Vault `secret/grafana/dev`              |
| `make env`                                                           | Generates `.env` from Vault                                            |
| `make down` / `make restart` / `make stop` / `make logs` / `make ps` | Stack management                                                       |
| `make clean`                                                         | `down -v` + removes `.env` (destructive)                               |

## Dashboards

| Dashboard                | UID                     | Content                                         |
| ------------------------ | ----------------------- | ----------------------------------------------- |
| `infra-local`            | `infra-local`           | Vault, Postgres, Redis, Prometheus self-scrape  |
| `ms-auth-local`          | `ms-auth-local`         | Auth metrics per `ms-auth.md` §14 (populated-empty) |
| `ms-notifications-local` | `ms-notifications-local` | Notifications per `ms-notifications.md` §16.1   |
| `ms-logging-local`       | `ms-logging-local`      | Logging pipeline per `ms-logging.md` §12        |
| `ms-ai-local`            | `ms-ai-local`           | AI agents per `ms-ai.md` §10 (service+agent)    |

Microservice dashboards reference the canonical PromQL contracts from the KB
docs (`node/nest-template/docs/kb/ms-*.md`) and render **"No data"** without
panel errors until the services run. Infra panels use live, verified series.

## Alerting

- `provisioning/alerting/contactpoints.yml` — contact point `sca-local`
  (loopback webhook, no external integration).
- `provisioning/alerting/policies.yml` — root notification policy, receiver
  `sca-local`.
- `provisioning/alerting/rules.yml` — `infra` group active
  (`up == 0` for 2m, severity `warning`); microservice rules `isPaused` until
  the services exist.

## How the secrets flow works (local)

1. `scripts/vault-secrets.sh` writes `GF_SECURITY_ADMIN_PASSWORD` (generated,
   charset-safe) into Vault `secret/grafana/dev` using the Vault root token.
2. `scripts/gen-env.sh` (`make env`) reads the secret and generates `.env`
   (gitignored, `chmod 600`).
3. `compose.yml` interpolates `.env` values (`GF_SECURITY_ADMIN_USER`,
   `GF_SECURITY_ADMIN_PASSWORD`, `GRAFANA_PORT`).

After a Vault re-init (`make clean` in `../vault`) the secret survives (KV
engine), but re-run `make env` to refresh `.env`.

## Networking

- **Grafana runs on the host network** (`network_mode: host`) and binds its UI
  to loopback only (`GF_SERVER_HTTP_ADDR=127.0.0.1`,
  `GF_SERVER_HTTP_PORT=${GRAFANA_PORT:-3000}`,
  `GF_SERVER_ROOT_URL=http://127.0.0.1:${GRAFANA_PORT:-3000}`). This is
  required because the host firewall (UFW, default deny) drops TCP from Docker
  bridges to host-network services.
- The datasource URL is therefore `http://127.0.0.1:9090` — never a
  `kafka-network` container name.
- Nothing is exposed on the LAN.

## Troubleshooting

| Symptom                                | Probable cause                       | Fix                                                              |
| -------------------------------------- | ------------------------------------ | ---------------------------------------------------------------- |
| `make up` times out                    | Prometheus not running/unhealthy     | `cd ../prometheus && make up` first                              |
| `/api/health` not `database: ok`       | Grafana still starting / DB locked   | Wait for healthcheck; `make logs` for detail                     |
| Datasource missing                     | Provisioning failed at start         | Check `make logs`; provisioning is read-only — `make up` to apply |
| Dashboards not listed                  | Invalid JSON / provider not loaded   | `python3 -m json.tool dashboards/*.json`; reload within 30s      |
| Infra panels empty (`vault_*`, `pg_*`) | Scrape job down on Prometheus        | `cd ../prometheus && make validate`                              |
| Microservice dashboards empty          | Services don't exist yet             | Expected; populated-empty by design                              |
| `make env` can't find the secret       | Vault is not running/unsealed        | `cd ../vault && make dev`                                        |

## Structure

```text
├── compose.yml                  # grafana (host network, loopback 3000)
├── Makefile                     # orchestrator
├── .env.example                 # non-secret vars and ports
├── provisioning/                # datasources/, dashboards/, alerting/
├── dashboards/                  # {service}-local.json (versioned)
├── scripts/                     # vault-secrets, gen-env, validate
├── docs/                        # architecture, data sources
└── .claude/skills/ + .opencode/ # agent skills and commands
```

## Production reference

Same provisioning concepts (datasource, dashboards, alerting) apply to
`../ansible/roles/observability/` in the production stack.
