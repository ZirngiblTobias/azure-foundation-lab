# Runbooks

| Runbook | Trigger | Tested |
|---|---|---|
| [Root filesystem almost full](disk-full.md) | Alert `alert-low-disk-space` | Controlled test (52 GB fill file) |
| [Port blocked by an NSG](nsg-port-blocked.md) | Connection failure (e.g. Bastion SSH) | Controlled test (NIC-level NSG) |
| [DNS resolution fails](dns-resolution.md) | Name resolution errors, missing monitoring data | Controlled test (non-existent custom DNS server) |
| [PrincipalNotFound on role assignment](rbac-principal-not-found.md) | Automation error after creating Entra ID objects | Occurred during the initial build |

Every runbook follows the same structure: Trigger → Impact → Diagnosis → Resolution → Verification → Prevention → Evidence.