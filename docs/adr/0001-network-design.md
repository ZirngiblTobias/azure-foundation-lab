# ADR 0001: Network design for the foundation lab

- Status: Accepted
- Date: 2026-12-08
- Owner: TZ

## Context
A lab with one Linux VM, no access from the internet, as close to zero cost as possible.
Since 31 March 2026, new VNets use private subnets by default (no outbound access
without an explicit outbound method).

## Decision
- VNet 10.10.0.0/16 with snet-app (10.10.1.0/24) and snet-mgmt (10.10.2.0/24)
  to separate workload and management.
- One NSG per subnet with an explicit deny-internet-inbound rule (priority 4000).
- Access only via Azure Bastion Developer; no inbound ports from the internet.
- Outbound via a Standard public IP on the VM, inbound blocked by the NSG.

## Alternatives considered
- NAT Gateway: Microsoft's recommended option, but with ongoing cost;
  out of proportion for a lab.
- No outbound access: no OS updates and no monitoring agent; not practical.

## Consequences
- Costs stay within the free tier.
- In production I would use a NAT Gateway or a firewall with user-defined routes.
- A static Standard public IP is billed hourly even while the VM is deallocated
  (~3.50 EUR/month). It is therefore removed between sessions (scripts/04c-outbound-remove.sh)
  and recreated before each session (scripts/04b-outbound.sh).