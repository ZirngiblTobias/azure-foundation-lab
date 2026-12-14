# Conventions

## Region
All resources are deployed to **Sweden Central** (`swedencentral`, short code `sdc`).
Enforced by the Azure Policy assignment `allowed-locations` on the resource group.

## Naming
Project short name: `fdlab`.
Top-level resources follow `<type>-<project>-<env>-<region>`. Resources that exist per instance
or only inside the VNet use shorter names.

| Resource type | Name | Notes |
|---|---|---|
| Resource group | `rg-fdlab-lab-sdc` | |
| Virtual network | `vnet-fdlab-lab-sdc` | 10.10.0.0/16 |
| Subnet (workloads) | `snet-app` | 10.10.1.0/24 |
| Subnet (management) | `snet-mgmt` | 10.10.2.0/24 |
| Network security groups | `nsg-app`, `nsg-mgmt` | one per subnet |
| NSG rules | `deny-internet-inbound` (4000), `allow-bastion-dev-ssh` (100) | see ADR 0001, 0002 |
| Virtual machine | `vm-fdlab-01` | Standard_B2pts_v2, Ubuntu 24.04 Arm64, 64 GB P6 |
| OS disk, NIC | auto-named by Azure CLI | deleted together with the VM |
| Public IP | `pip-vm-fdlab-01` | outbound only, inbound blocked by NSG |
| Bastion | `bas-fdlab-lab-sdc` | Developer SKU |
| Log Analytics workspace | `log-fdlab-lab-sdc` | 30-day retention, 0.1 GB daily cap |
| Data collection rule | `dcr-fdlab-linux` | template: `monitoring/dcr-linux.json` |
| DCR association | `dcra-vm-fdlab-01` | |
| Action group | `ag-fdlab-email` | |
| Alert rules | `alert-ssh-failed-logins`, `alert-low-disk-space` | queries: `monitoring/*.kql` |
| Entra ID groups | `grp-fdlab-readers`, `grp-fdlab-operators`, `grp-fdlab-netadmins` | see `docs/rbac.md` |
| Policy assignments | `allowed-locations`, `inherit-tag-project`, `inherit-tag-owner`, `inherit-tag-env`, `require-env-lab` | see ADR 0003 |

## Required tags
| Tag | Value |
|---|---|
| `project` | `foundation-lab` |
| `owner` | `TZ` |
| `env` | `lab` |

Missing tags are inherited from the resource group (Modify policy); any `env` value other
than `lab` is denied (Deny policy). See ADR 0003.

## Scripts
- Numbered in run order (`01-…` to `07b-…`); letter suffixes for steps added later.
- Written in English, including comments and output.
- Every script starts with a short header comment and uses `set -euo pipefail`.
- Idempotent where possible, so a script can safely be run again.
- `OWNER` defaults to `TZ`. Runtime values such as `ALERT_EMAIL` or `SSH_PUB` come from
  environment variables and are never hard-coded.

## Commits
[Conventional Commits](https://www.conventionalcommits.org/): `feat`, `fix`, `docs`, `chore`,
`refactor`, with an optional scope, e.g. `feat(monitoring): …`.

## Secrets and screenshots
- Never commit keys, `.env` files, passwords, tokens, e-mail addresses or the subscription ID.
- Screenshots must not show subscription or tenant IDs, workspace IDs, public IPs,
  e-mail addresses, user names or host names of the local machine.
- Mask IDs in terminal output, e.g. `… 2>&1 | sed "s/$SUB/<subscription-id>/g"`.

## Cost control
- Subscription budget `budget-fdlab-monthly`: 5 EUR per month, e-mail at 80 % actual and 100 % forecast.
- VM deallocated and outbound public IP removed after every session (`scripts/04c-outbound-remove.sh`).
- Log Analytics daily cap 0.1 GB; free tier services only (see ADR 0001–0004).