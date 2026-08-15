# Grafana — Alerting

> The notification pipeline end to end: from the alert rule that evaluates a Prometheus query, through the notification policy that groups and throttles, to the contact point that delivers (or in this stack, deliberately discards) the notification.

## Components

| Resource | File | What it is |
|---|---|---|
| Alert rules | `provisioning/alerting/rules.yml` | The conditions that fire alerts |
| Notification policy | `provisioning/alerting/policies.yml` | Routing, grouping and throttling |
| Contact point | `provisioning/alerting/contactpoints.yml` | Where the notification goes |

## The pipeline

1. **Evaluation** — every group evaluates its rules at `interval: 1m`. The `infra` group is active; the `microservices` group is `isPaused`.
2. **States** — a rule is `Normal` until the query crosses the threshold, then `Pending`; only after it stays in Pending for the whole `for` duration does it become `Firing`. `infra-targets-down` fires when `up == 0` for 2 minutes.
3. **Routing** — firing alerts go to the root notification policy (receiver `sca-local`), grouped by `grafana_folder` + `alertname`.
4. **Timing** — `group_wait: 30s` (collect the batch), `group_interval: 5m` (re-evaluate the group), `repeat_interval: 4h` (resend the same alert at most every 4h).
5. **Delivery** — the contact point `sca-local` is a webhook that POSTs to `http://127.0.0.1:9/sca-local`, the discard port. Notifications are generated and sent to nowhere: this is deliberate ("no external integration"). `disableResolveMessage: false` also sends a notification when the alert returns to `Normal`.

## The webhook payload

The webhook receives Grafana's JSON payload: `status` (`firing` / `resolved`), `labels` (including `severity` and `service`), `annotations` (the `summary`), the evaluated `values`, and a stable `fingerprint` that identifies the alert instance.

## Rules in this repo

| Rule | Group | State | Condition |
|---|---|---|---|
| Scraped targets down (`infra-targets-down`) | `infra` | Active | `up == 0` for 2m, `severity: warning` |
| Auth: login failure rate high | `microservices` | Paused | login failures > 0.5 req/s for 5m |
| Notifications: provider failover rate high | `microservices` | Paused | failover ratio > 20% for 5m |
| Logging: audit consumer lag high | `microservices` | Paused | lag > 1000 events for 10m |
| AI: agent failover rate high | `microservices` | Paused | per-agent LLM failover > 20% for 5m |

### Enabling a microservice rule

1. Enable the service's scrape job in `prometheus/prometheus.yml` (the `127.0.0.1:9101`–`9104` jobs stay commented).
2. Flip `isPaused: false` for the rule in `provisioning/alerting/rules.yml`.
3. Restart Grafana with `make up` (alerting is read at container start).

## What notifications could execute

The webhook contact point can target any HTTP endpoint, so notifications can drive actions: an email notifier pointed at MailHog (`127.0.0.1:1025` SMTP, already in the stack), or a small relay that transforms the payload and creates a GitHub issue via the GitHub Issues API. The payload's `status` (`firing`/`resolved`), `severity` and `fingerprint` give a handler everything it needs to act and to deduplicate. Any action-taking endpoint must validate the payload's authenticity, because it listens on the host.

## Pointers

- [provisioning.md](provisioning.md) — how the alerting files are applied.
- [concepts.md](concepts.md) — alert rule, contact point, notification policy.
- [data-sources.md](data-sources.md) — the metric namespaces behind the rules.
- [README.md](../README.md) — commands and troubleshooting.

## Status

Active — the `infra` group monitors the live stack; the `microservices` group is paused until the services exist.
