# Architecture

Diagrams follow the [C4 model](https://c4model.com/): level 1 (system context) and a deployment view
of the Azure resources. They are written in Mermaid, so GitHub renders them directly and they are
versioned together with the code.

## System context (C4 level 1)

```mermaid
flowchart LR
  op["👤 <b>Lab operator</b><br/>Builds, operates and tests<br/>the lab (owner TZ)"]
  repo["<b>GitHub repository</b><br/>Scripts, KQL, ADRs, runbooks<br/>[external system]"]
  lab["<b>Azure Foundation Lab</b><br/>Secure, monitored Linux workload<br/>in Azure, built from scripts<br/>[software system]"]
  mail["<b>E-mail</b><br/>Alert notifications<br/>[external system]"]
  ubuntu["<b>Ubuntu package mirrors</b><br/>OS updates via outbound HTTPS<br/>[external system]"]
  op -- "Versions code in" --> repo
  op -- "Deploys via Azure CLI,<br/>connects via Bastion (HTTPS)" --> lab
  lab -- "Sends alerts to" --> mail
  mail -- "Notifies" --> op
  lab -- "Pulls updates from" --> ubuntu
  classDef person fill:#08427b,stroke:#052e56,color:#fff
  classDef system fill:#1168bd,stroke:#0b4884,color:#fff
  classDef ext fill:#999999,stroke:#6b6b6b,color:#fff
  class op person
  class lab system
  class repo,mail,ubuntu ext
```

## Deployment view (Azure)

```mermaid
flowchart TB
  op["👤 Lab operator"]:::person
  subgraph entra["Microsoft Entra ID"]
    grp["grp-fdlab-readers<br/>grp-fdlab-operators<br/>grp-fdlab-netadmins"]
  end
  subgraph rg["Resource group rg-fdlab-lab-sdc · Sweden Central"]
    pol["Azure Policy<br/>allowed-locations<br/>inherit-tag-* (Modify)<br/>require-env-lab (Deny)"]
    bas["Bastion Developer<br/>bas-fdlab-lab-sdc"]
    subgraph vnet["vnet-fdlab-lab-sdc · 10.10.0.0/16"]
      subgraph app["snet-app · 10.10.1.0/24 · nsg-app"]
        vm["vm-fdlab-01<br/>Ubuntu 24.04 Arm64 · B2pts_v2<br/>Azure Monitor Agent"]
      end
      subgraph mgmt["snet-mgmt · 10.10.2.0/24 · nsg-mgmt"]
        res["reserved for management"]
      end
    end
    pip["pip-vm-fdlab-01<br/>outbound only · removed between sessions"]
    subgraph mon["Monitoring"]
      dcr["dcr-fdlab-linux<br/>syslog auth · disk counters"]
      law["log-fdlab-lab-sdc<br/>Log Analytics · 30 days · 0.1 GB/day cap"]
      alr["alert-ssh-failed-logins<br/>alert-low-disk-space"]
      ag["ag-fdlab-email"]
    end
  end
  internet(("Internet"))
  op -- "HTTPS (portal)" --> bas
  bas -- "SSH 22 from 168.63.129.16" --> vm
  internet -. "inbound denied (NSG)" .-x vm
  vm -- "outbound HTTPS" --> pip --> internet
  vm -- "via DCR" --> dcr --> law
  law --> alr --> ag
  ag -- "e-mail" --> op
  grp -. "role assignments" .-> rg
  classDef az fill:#1168bd,stroke:#0b4884,color:#fff
  classDef sec fill:#dbe9f7,stroke:#1168bd,color:#0b2a4a
  class vm,bas,law,dcr,alr,ag,pip az
  class pol,grp,res sec
  classDef person fill:#08427b,stroke:#052e56,color:#fff
```

## Key points
- **No inbound access from the internet.** The subnet NSG denies all inbound internet traffic;
  administration runs through Bastion Developer from the Azure platform address 168.63.129.16
  ([ADR 0001](adr/0001-network-design.md), [ADR 0002](adr/0002-vm-access.md)).
- **Outbound only when needed.** The public IP exists only during lab sessions to avoid hourly charges.
- **Governance by default.** Location and tags are enforced by Azure Policy
  ([ADR 0003](adr/0003-tag-governance.md)); access is granted to Entra ID groups at resource group scope
  ([rbac.md](rbac.md)).
- **Monitoring as code.** The data collection rule and alert queries live in `monitoring/`
  ([ADR 0004](adr/0004-monitoring.md)); runbooks in [runbooks/](runbooks/README.md).
