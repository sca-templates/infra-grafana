---
description: Run the full Grafana validation suite (shellcheck, compose, health, datasources, dashboards).
agent: build
---

# Validate

Run `make validate` from the repo root and report the result. If a check fails, isolate it with the individual commands in the `grafana-validate` skill and fix it, then re-run `make validate`.
