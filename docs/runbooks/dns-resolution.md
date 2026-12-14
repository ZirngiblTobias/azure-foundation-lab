# Runbook: DNS resolution fails on the VM

| | |
|---|---|
| **Trigger** | Package updates or outbound calls fail with name resolution errors; monitoring data may stop |
| **Affected** | `vm-fdlab-01`, VNet `vnet-fdlab-lab-sdc` |
| **Owner** | TZ |

## Impact
The VM cannot resolve names: `apt` fails, outbound integrations fail, and the Azure Monitor Agent
may stop sending data once cached addresses expire. Bastion access still works (no DNS needed).

## Background
By default, VMs use Azure-provided DNS (168.63.129.16) via DHCP. If custom DNS servers are set on
the VNet, every VM uses them after its next DHCP renewal or restart. An unreachable or wrong
custom DNS server breaks resolution for the whole VNet.

## Diagnosis
1. On the VM, check which resolver is used and whether resolution works:
   ```bash
   resolvectl status eth0 | grep -E "Current DNS|DNS Servers"
   getent hosts ubuntu.com; echo "exit code: $?"
   dig +time=2 +tries=1 ubuntu.com
   ```
2. Query Azure DNS directly to separate network problems from resolver problems:
   ```bash
   dig +time=2 +tries=1 @168.63.129.16 ubuntu.com +short
   ```
   If this works while the default resolver times out, the configured DNS server is the problem.
3. Check the DNS configuration of the VNet (and the NIC, which can override it):
   ```bash
   az network vnet show -g rg-fdlab-lab-sdc -n vnet-fdlab-lab-sdc --query "dhcpOptions" -o json
   az network nic show -g rg-fdlab-lab-sdc -n <nic-name> --query "dnsSettings" -o json
   ```
4. Optional: check for a gap in agent data in Log Analytics:
   `Heartbeat | summarize LastHeartbeat = max(TimeGenerated) by Computer`

## Resolution
- Wrong or unreachable custom DNS server: revert to Azure-provided DNS (after checking the change
  with whoever made it):
  ```bash
  az network vnet update -g rg-fdlab-lab-sdc -n vnet-fdlab-lab-sdc --remove dhcpOptions.dnsServers
  ```
- Or correct the address if a custom DNS server is intended.
- Apply the change on the VM: `sudo networkctl renew eth0` (or restart the VM).

## Verification
- `resolvectl` shows 168.63.129.16 (or the intended DNS server).
- `getent hosts ubuntu.com` returns addresses; `sudo apt update` works.

## Prevention
- DNS settings are part of the network script (`scripts/03-network.sh`) and changed only via Git.
- Test a new custom DNS server on a single NIC (`dnsSettings`) before setting it on the whole VNet.
- Keep the Heartbeat-based view in Log Analytics to notice when a VM stops reporting.

## Evidence
Controlled test with a non-existent custom DNS server 10.10.2.53 on the VNet:
- Symptom on the VM: [runbook-dns-symptom.png](../images/runbook-dns-symptom.png)
- Cause in Azure: [runbook-dns-diagnosis.png](../images/runbook-dns-diagnosis.png)
- After the fix: [runbook-dns-fixed.png](../images/runbook-dns-fixed.png)