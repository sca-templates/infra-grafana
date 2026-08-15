# Grafana Alerting — provisioned by file

Grafana 11 alerting is provisioned here, versioned and idempotent:

| File                 | Contents                                                                     |
| -------------------- | ---------------------------------------------------------------------------- |
| `contactpoints.yml`  | Contact point `sca-local` (loopback webhook, no external integration)        |
| `policies.yml`       | Root notification policy with receiver `sca-local`                           |
| `rules.yml`          | Alert rules: `infra` group active; microservice rules `isPaused` until the services exist |

Files are created in the provisioning step; edits require a Grafana restart
(`make up`) since alerting provisioning is read-only at container start.
