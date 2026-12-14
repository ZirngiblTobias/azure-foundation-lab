# Runbook: Root filesystem almost full

| | |
|---|---|
| **Trigger** | Alert `alert-low-disk-space` (severity 1): average free space on `/` below 15 % for 15 minutes |
| **Affected** | `vm-fdlab-01` (Ubuntu 24.04, 64 GB OS disk) |
| **Owner** | TZ |

## Impact
Services can no longer write logs or temporary files; package updates and the Azure Monitor
Agent may fail. At 100 % the VM can become unreachable via SSH.

## Diagnosis
1. Confirm the alert in Azure Monitor and check the trend in Log Analytics:
   ```kql
   Perf
   | where ObjectName == "Logical Disk" and CounterName == "% Free Space" and InstanceName == "/"
   | where TimeGenerated > ago(2h)
   | project TimeGenerated, CounterValue
   ```
   A sudden drop points to a single large file; a slow decline points to logs or data growth.
2. Connect via Bastion and check usage:
   ```bash
   df -h /
   sudo du -xh / --max-depth=2 2>/dev/null | sort -rh | head -10
   sudo find / -xdev -type f -size +1G -exec ls -lh {} + 2>/dev/null
   journalctl --disk-usage
   ```

## Resolution
Choose the matching cause:
- **Large unexpected file:** verify what it is and who created it, then remove it (`sudo rm <file>`).
- **System journal too large:** `sudo journalctl --vacuum-size=200M`
- **Package cache:** `sudo apt clean`
- **Legitimate growth:** increase the disk (`az disk update --size-gb …`). Note: sizes above
  64 GB (P6) leave the free tier and are billed.

## Verification
- `df -h /` shows free space above 15 %.
- The alert resolves automatically at the next evaluation (auto-mitigate is enabled).

## Prevention
- Keep the alert threshold at 15 % so there is time to react before the disk is full.
- Limit the journal size permanently: `SystemMaxUse=200M` in `/etc/systemd/journald.conf`.
- Store large temporary data outside the OS disk.

## Evidence
- Alert fired during a controlled test with a 52 GB fill file:
  [alerts-fired.png](../images/alerts-fired.png), [kql-low-disk.png](../images/kql-low-disk.png)
- Diagnosis output: [runbook-disk-diagnosis.png](../images/runbook-disk-diagnosis.png)