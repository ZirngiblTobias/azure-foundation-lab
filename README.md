# Azure Foundation Lab

> **A secure, monitored and fully reproducible Linux workload in Azure, built entirely from
> scripts at (almost) zero cost.** No open management ports, governance by policy, KQL-based
> alerting, tested runbooks, and a complete teardown and rebuild in under 12 minutes.

![Status](https://img.shields.io/badge/status-complete-brightgreen)
![Azure](https://img.shields.io/badge/Azure-Sweden%20Central-0078D4)
![Shell](https://img.shields.io/badge/automation-Azure%20CLI%20%2B%20Bash-4EAA25)
![Cost](https://img.shields.io/badge/cost-%3C%201%20USD%2Fmonth-blue)

![Both alerts fired during a controlled test](docs/images/alerts-fired.png)

**Status:** complete · **Last update:** 2026-12

---

## Contents
[Problem](#problem) · [Goals](#goals) · [Architecture](#architecture) · [What it shows](#what-it-shows) ·
[Quickstart](#quickstart) · [Verification](#verification) · [Security](#security) ·
[Costs and cleanup](#costs-and-cleanup) · [Limitations](#limitations) ·
[Lessons learned](#lessons-learned) · [Repository layout](#repository-layout)

## Problem
Small Azure environments often start as click-built portal resources: management ports open to
the internet, no consistent tags, no monitoring, and nobody knows whether the setup can be rebuilt.
Costs creep in through forgotten resources. This lab shows how even a single VM can be run the way
an enterprise landing zone would expect it – secure by default, governed, observable and
reproducible.

## Goals
- No inbound access from the internet; administration only via Azure Bastion.
- Location and tags enforced by Azure Policy, access granted to groups, not people.
- Detection of failed SSH logins and a nearly full disk within about 20 minutes, with e-mail alerts.
- Complete teardown and rebuild from this repository in **under 60 minutes**.
- Running costs **below 5 USD per month**.
- **Non-goals:** high availability, production workloads, Terraform (covered in a later project).

## Architecture
```mermaid
flowchart LR
  op["Operator"] -- "HTTPS (portal)" --> bas["Bastion Developer"]
  bas -- "SSH 22" --> vm["vm-fdlab-01<br/>Ubuntu 24.04 Arm64<br/>Azure Monitor Agent"]
  inet(("Internet")) -. "inbound denied (NSG)" .-x vm
  vm -- "outbound HTTPS<br/>(during sessions only)" --> inet
  vm -- "DCR: auth syslog,<br/>disk counters" --> law["Log Analytics"]
  law --> alr["2 KQL alerts"] --> mail["E-mail"]
  pol["Azure Policy<br/>locations · tags"] -. "governs" .-> vm
```
- **Full C4 diagrams** (system context and deployment view): [docs/architecture.md](docs/architecture.md)
- **Decisions:** [docs/adr](docs/adr/)
  - [ADR 0001](docs/adr/0001-network-design.md) – network design and outbound access
  - [ADR 0002](docs/adr/0002-vm-access.md) – VM access via Bastion Developer
  - [ADR 0003](docs/adr/0003-tag-governance.md) – tag governance with Modify and Deny policies
  - [ADR 0004](docs/adr/0004-monitoring.md) – monitoring with Azure Monitor Agent and log alerts
- **Naming, tags and conventions:** [docs/conventions.md](docs/conventions.md)

## What it shows
| Area | Implementation | Evidence |
|---|---|---|
| Network security | Private subnets, NSG denies all inbound internet traffic, no NIC-level NSGs | `nc` to port 22 times out; [ADR 0001](docs/adr/0001-network-design.md) |
| Secure access | Bastion Developer, SSH keys only, one narrowly scoped NSG rule | [Bastion session](docs/images/bastion-ssh-session.png) |
| Governance | Allowed locations; tags inherited (Modify), wrong `env` denied (Deny) | [Deny](docs/images/policy-deny-env.png), [Modify](docs/images/policy-modify-inherit.png) |
| Identity | Three Entra ID groups with least-privilege roles on the resource group | [docs/rbac.md](docs/rbac.md) |
| Monitoring | AMA, data collection rule, KQL alerts versioned in `monitoring/` | [Data flow](docs/images/monitoring-data-flow.png), [failed SSH](docs/images/kql-failed-ssh.png), [low disk](docs/images/kql-low-disk.png) |
| Operations | Four runbooks, each tested with a controlled failure | [docs/runbooks](docs/runbooks/README.md) |
| Reproducibility | One-command teardown and rebuild | Cleanup 3 min 45 s, rebuild 7 min 21 s – [docs/reproducibility.md](docs/reproducibility.md) |
| Cost control | Budget alerts, free tier, public IP removed between sessions | [Budget](docs/images/budget-alert.png) |

## Quickstart
**Prerequisites**
- Azure subscription with quota for `Standard_B2pts_v2` (Bpsv2 family) in Sweden Central
- Azure CLI 2.61 or newer, Bash (macOS or Linux), `az login` done
- An SSH key pair outside the repository:
  ```bash
  ssh-keygen -t ed25519 -f ~/.ssh/azlab_ed25519 -C "azlab"
  ```

**Deploy**
```bash
git clone https://github.com/ZirngiblTobias/azure-foundation-lab.git && cd azure-foundation-lab
ALERT_EMAIL=you@example.com bash scripts/deploy-all.sh
```
Expected: all scripts run in order and finish with `Lab deployed in … min`. Monitoring data
arrives after about 10–15 minutes.

**Daily use**
```bash
az vm start -g rg-fdlab-lab-sdc -n vm-fdlab-01 && bash scripts/04b-outbound.sh
# connect: Azure portal → vm-fdlab-01 → Connect → Bastion → SSH private key from local file
az vm deallocate -g rg-fdlab-lab-sdc -n vm-fdlab-01 && bash scripts/04c-outbound-remove.sh
```

**Remove everything**
```bash
bash scripts/99-cleanup.sh
```

## Verification
- **Policies:** a resource with `env=prod` is rejected; a resource without tags inherits all three.
- **Access:** SSH via Bastion works; port 22 on the public IP is closed.
- **Monitoring:** eight invalid SSH logins and a 52 GB fill file triggered both alerts and e-mails.
- **Runbooks:** each failure scenario was injected, diagnosed and fixed (see the evidence in each runbook).
- **Rebuild:** full teardown and rebuild documented in [docs/reproducibility.md](docs/reproducibility.md).

## Security
- No secrets in the repository: SSH keys stay in `~/.ssh`, the alert e-mail address is passed at
  runtime (`ALERT_EMAIL`), the DCR template uses a placeholder instead of the workspace ID.
- Subscription and tenant IDs, e-mail addresses and public IPs are masked in all screenshots.
- `.gitignore` excludes keys, `.env` files and Terraform state; the history was scanned with gitleaks.
- Least privilege: roles are assigned to groups at resource group scope only.

## Costs and cleanup
| Item | Assumption | Per month |
|---|---|---|
| VM `Standard_B2pts_v2` + 64 GB P6 disk | Free tier (750 h, 2 × P6) | 0 USD |
| Bastion Developer | Free SKU | 0 USD |
| Log Analytics | < 5 GB ingestion (free), 30-day retention, 0.1 GB daily cap | 0 USD |
| Standard public IP | Billed hourly; only during sessions, removed afterwards | ≈ 0 USD |
| Two log search alerts | 15-minute frequency, only while the lab is deployed | ≈ 1 USD if running all month |
| **Actual cost, December 2026** | Almost entirely the static public IP before it was removed between sessions; alerts ran only a few days | **0.34 USD** |
| **While the lab is removed** | `scripts/99-cleanup.sh`; rebuild in about 7 minutes | **0 USD** |

A budget of 5 USD per month sends e-mails at 50 %, 90 % and 100 % actual and 100 % forecasted cost.
Cleanup: `bash scripts/99-cleanup.sh` removes the workspace (permanently), the resource group and
the Entra ID groups.

## Limitations
- Single VM without high availability; Bastion Developer allows one session at a time and is not
  meant for production.
- Alert detection delay of up to about 20 minutes (ingestion plus 15-minute evaluation).
- Automation uses Azure CLI and Bash, not a declarative IaC tool; drift is not detected automatically.
- The Modify policy needs a managed identity with Contributor on the resource group.

## Lessons learned
1. **Rebuild tests find what reviews miss.** The first rebuild failed immediately: the resource
   group and the location policy had been created by hand. Three more gaps were found and fixed.
2. **Governance needs to anticipate side effects.** A pure "deny if tag is missing" policy would
   have blocked VM extensions; Modify plus Deny solved it.
3. **Costs hide in small things.** A static public IP was billed while the VM was deallocated;
   it is now removed between sessions.
4. **Platform defaults change.** New VNets have private subnets without default outbound access
   since March 2026, which made outbound access an explicit design decision.

## Roadmap
- [ ] Rebuild the same environment with Terraform (project 3)
- [ ] CI pipeline with shellcheck and gitleaks on every push
- [ ] Activity log alert on NSG and policy changes

## Repository layout
```text
├── scripts/            numbered deployment scripts, deploy-all.sh, 99-cleanup.sh
├── monitoring/         DCR template and KQL queries for the alerts
├── docs/
│   ├── adr/            architecture decision records 0001–0004
│   ├── runbooks/       four tested runbooks
│   ├── images/         evidence screenshots
│   ├── architecture.md conventions.md rbac.md reproducibility.md
└── README.md
```

## License and AI assistance
License: MIT (see [LICENSE](LICENSE)).
Parts of this project were created with the help of an AI assistant. Architecture, decisions,
tests and all evidence were reviewed, executed and verified by the author.

## Author
Tobias Zirngibl · [GitHub](https://github.com/ZirngiblTobias)
