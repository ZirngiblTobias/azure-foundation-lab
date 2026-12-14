# Reproducibility test

The complete lab was destroyed and rebuilt from this repository to prove that it is fully
automated and reproducible.

## Procedure
1. `bash scripts/99-cleanup.sh` – removes workspace (permanently), resource group and Entra ID groups.
2. `ALERT_EMAIL=… bash scripts/deploy-all.sh` – runs all numbered scripts in order.
3. Smoke tests: policy and role assignments, tags, Bastion login, outbound access, monitoring data.

## Result (2026-12-14)

| Step | Duration | Result |
|---|---|---|
| Cleanup | 3 min 45 s | ✅ All resources and groups removed ([cleanup-run.png](images/cleanup-run.png)) |
| Rebuild | 7 min 21 s | ✅ Target < 60 min met ([rebuild-duration.png](images/rebuild-duration.png)) |
| Policies | – | ✅ 5 assignments |
| RBAC | – | ✅ 3 groups with roles on the resource group |
| Tags on VM extension | – | ✅ Inherited via Modify policy |
| Bastion login, outbound | – | ✅ |
| Monitoring data | ~15 min | ✅ Heartbeat, Syslog and Perf arriving |

## Findings and fixes
| Finding | Fix |
|---|---|
| Resource group and allowed-locations policy had been created manually and were missing from the automation | Added `01-resource-group.sh` and `02-policy-locations.sh` |
| On a fresh workspace, alert query validation fails because the tables do not exist yet | `--skip-query-validation true` in `07b-alerts.sh` |
| The Deny policy could reject the DCR before the Modify policy is active | Tags set explicitly on the DCR in `07-monitoring.sh` |
| A deleted Log Analytics workspace stays soft-deleted for 14 days and blocks the name | Cleanup deletes it with `--force` |

## How to repeat
```bash
bash scripts/99-cleanup.sh
ALERT_EMAIL=you@example.com bash scripts/deploy-all.sh
```