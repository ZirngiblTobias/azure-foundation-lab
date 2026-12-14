# ADR 0002: VM access via Azure Bastion Developer

- Status: Accepted
- Date: 2026-12-09
- Owner: TZ

## Context
The lab VM (vm-fdlab-01) has no inbound access from the internet. The subnet NSG denies all
inbound internet traffic (see ADR 0001). Administrative SSH access is still needed, at zero cost.

## Decision
Use Azure Bastion with the Developer SKU (bas-fdlab-lab-sdc):
- Browser-based SSH through the Azure portal, key-based authentication only.
- No public IP and no AzureBastionSubnet required.
- One NSG rule on nsg-app allows SSH (TCP 22) only from the Azure platform address
  168.63.129.16 into snet-app. All other inbound internet traffic stays denied.

## Alternatives considered
- **Public SSH with IP allowlist:** exposes port 22 to the internet; home IP is dynamic.
- **Bastion Basic/Standard:** native client and concurrent sessions, but billed hourly.
- **Just-in-time VM access (Defender for Cloud):** requires a paid Defender plan.
- **VPN gateway:** billed hourly, oversized for a single-user lab.

## Consequences
- Free of charge, no exposed management ports.
- Limitations: one connection at a time, portal only (no `az network bastion ssh`),
  no VNet peering, not suitable for production.
- Upgrade path: Basic/Standard requires an AzureBastionSubnet (/26) and a Standard public IP.
- Evidence: SSH session via Bastion works; `nc` to the public IP on port 22 times out.
- Confirmed: the Bastion connection error explicitly requires TCP 22 from 168.63.129.16
  (see docs/images/runbook-nsg-symptom.png).