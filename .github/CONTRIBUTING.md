# Contributing to sca-grafana

> Grafana observability for the local stack — dashboards, alerting and data sources provisioned from versioned files, backed by the central Prometheus TSDB. Docs-as-code: all changes land through a PR with review.

## Ground rules

- **English only** — notes, commits, and PR descriptions are written in English.
- **No secrets in the repo** — `.env` is gitignored and generated from Vault; never commit the admin password or tokens. New configuration with secrets goes through `scripts/vault-secrets.sh` and `scripts/gen-env.sh`.
- **Provisioning as code** — datasources, dashboards and alert rules are versioned files, never created by hand in the UI without exporting them.
- **Docs-as-code** — every change goes through a pull request and is reviewed.
- **One line per paragraph** — documentation paragraphs are single lines (no hard-wrapped line breaks).

## Repository layout

```text
compose.yml              Grafana service (host network, loopback 3000)
Makefile                 help | setup | all | up | down | stop | restart | logs | ps | validate | clean | env | vault-secrets
provisioning/            datasources/, dashboards/, alerting/ (versioned)
dashboards/              {service}-local.json (versioned dashboards)
scripts/                 vault-secrets.sh | gen-env.sh | validate.sh
docs/                    INDEX, concepts, architecture, provisioning, data-sources, dashboards, alerting
.env.example             Non-secret defaults, ports and ENVIRONMENT
.github/                 CI, PR template, dependabot, markdown link-check config
```

## Adding or changing a dashboard, datasource or alert

1. Dashboards: add/edit `dashboards/{service}-local.json` following the PromQL contracts in the KB docs (`node/nest-template/docs/kb/ms-*.md`). Microservice dashboards reference real series so they render "No data" without panel errors once the service exists.
2. Data sources: edit `provisioning/datasources/datasources.yml` (`editable: false`, stable `uid`s; Prometheus at `http://127.0.0.1:9090`). Loki/Tempo blocks stay commented until those services exist.
3. Alert rules: edit `provisioning/alerting/rules.yml`. Infra rules are active; rules that depend on microservice metrics stay `isPaused: true` (commented in the YAML) until the service exists.
4. If the service must be discoverable, register it in `consul/scripts/register-services.sh` (TCP check on `127.0.0.1:<port>`) and add it to `EXPECTED` in `consul/scripts/validate.sh`.
5. If a new host port appears, add it to `.env.example` and the compose file.
6. Update the README tables (ports, dashboards, monitored services) and the docs under `docs/` when behavior changes.

## Contribution flow

1. Branch off `main`: `git checkout -b feat/<topic>`.
2. Create or edit the files following the conventions above.
3. Run the checks (see Tooling).
4. Open a PR and fill the checklist from the template.

## Definition of done

- [ ] Content is in English.
- [ ] `.env.example` is updated when new variables are added.
- [ ] No secrets or tokens are committed.
- [ ] `make validate` passes locally.
- [ ] Dashboard JSON is valid (`python3 -m json.tool dashboards/*.json`).
- [ ] `docker compose -f compose.yml config --quiet` passes.
- [ ] `shellcheck scripts/*.sh` passes.
- [ ] `markdownlint` and link check pass (CI runs them too).
- [ ] `README.md` is updated when the stack, ports or commands change.
- [ ] The sca-docs vault note `04-infrastructure/grafana.md` is kept in sync when topology or ports change.

## Tooling

```sh
# Validate the whole stack (shellcheck, compose, health, datasources)
make validate

# Lint markdown
npx --yes markdownlint-cli2 README.md AGENTS.md CLAUDE.md .github/PULL_REQUEST_TEMPLATE.md .github/CONTRIBUTING.md docs/**/*.md .claude/skills/**/SKILL.md .opencode/command/*.md

# Check links in a single file (config lives in .github/)
npx --yes markdown-link-check -c .github/markdown-link-check.json <file>
```

## License

This repository is licensed under the MIT License (see [LICENSE](../LICENSE)).
