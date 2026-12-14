# Runbook: Port blocked by a network security group

| | |
|---|---|
| **Trigger** | Connection failure reported by a user or service, e.g. SSH via Bastion no longer works |
| **Affected** | `vm-fdlab-01`, subnet `snet-app` |
| **Owner** | TZ |

## Impact
Administrative access (SSH via Bastion) or application traffic to the VM fails although the VM
itself is healthy.

## Background
Inbound traffic is evaluated by the NSG on the subnet **and** by an NSG on the network interface,
if one is attached. Traffic must be allowed by both. A rule that allows a port on the subnet NSG
does not help if a NIC-level NSG denies it.

## Diagnosis
1. Rule out the VM: check that it is running and the agent is healthy
   (`Heartbeat` in Log Analytics still arrives).
2. Ask Azure which rule decides on the flow (Network Watcher – IP flow verify):
   ```bash
   az network watcher test-ip-flow -g rg-fdlab-lab-sdc --vm vm-fdlab-01 \
     --direction Inbound --protocol TCP --local 10.10.1.4:22 --remote 10.10.2.10:50000 -o table
   ```
   IP flow verify does not accept the Azure platform address 168.63.129.16 that Bastion Developer
   uses (`IpAddressInRestrictedAddressSpace`). Use an address from the VNet instead; rules with
   source `*` are evaluated the same way.
3. List the effective inbound rules per NSG on the NIC:
   ```bash
   az network nic list-effective-nsg -g rg-fdlab-lab-sdc -n <nic-name> \
     --query "value[].{NSG:networkSecurityGroup.id, Inbound:effectiveSecurityRules[?direction=='Inbound'].[priority, name, access, destinationPortRange]}" -o yaml
   ```
   More than one NSG in the output means a NIC-level NSG is attached.
4. Find out who changed what and when: Activity log of the resource group
   (operations on `networkSecurityGroups` and `networkInterfaces`, field `caller`).

## Resolution
- Remove the NIC-level NSG after checking with the person who attached it:
  ```bash
  az network nic update -g rg-fdlab-lab-sdc -n <nic-name> --remove networkSecurityGroup
  ```
- If the rule is intended, add the required allow rule to that NSG instead.

## Verification
- IP flow verify returns `Allow` (rule `AllowVnetInBound` for a source inside the VNet).
- SSH via Bastion works again (end-to-end check for the platform address).

## Prevention
- Convention: NSGs only at subnet level, never on NICs (see `docs/conventions.md`).
  `scripts/04-vm.sh` creates the VM with `--nsg ""` for this reason.
- Network changes only via scripts in this repository (reviewable in Git), not ad hoc in the portal.
- Optional: Azure Policy to audit or deny NSGs on network interfaces.

## Evidence
Controlled test with a NIC-level NSG `nsg-nic-test` denying TCP 22:
- Symptom: [runbook-nsg-symptom.png](../images/runbook-nsg-symptom.png)
- Diagnosis (IP flow verify + effective rules): [runbook-nsg-diagnosis.png](../images/runbook-nsg-diagnosis.png)
- After the fix: [runbook-nsg-fixed.png](../images/runbook-nsg-fixed.png)