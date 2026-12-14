#!/usr/bin/env bash
# Sets up monitoring for the lab VM: Log Analytics workspace (30-day retention, daily cap),
# system-assigned managed identity, Azure Monitor Agent, a data collection rule for
# auth syslog and disk counters, and the rule association. See docs/adr/0004-monitoring.md.
set -euo pipefail
RG="rg-fdlab-lab-sdc"; LOC="swedencentral"; VM="vm-fdlab-01"
LAW="log-fdlab-lab-sdc"; DCR="dcr-fdlab-linux"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"
DIR="$(cd "$(dirname "$0")/.." && pwd)/monitoring"

az monitor log-analytics workspace create -g "$RG" -n "$LAW" -l "$LOC" \
  --sku PerGB2018 --retention-time 30 --quota 0.1 --tags $TAGS --output none
LAW_ID=$(az monitor log-analytics workspace show -g "$RG" -n "$LAW" --query id -o tsv)
echo "Workspace $LAW ready (30-day retention, 0.1 GB daily cap)."

az vm identity assign -g "$RG" -n "$VM" --output none
echo "System-assigned managed identity enabled on $VM."

az vm extension set -g "$RG" --vm-name "$VM" --name AzureMonitorLinuxAgent \
  --publisher Microsoft.Azure.Monitor --enable-auto-upgrade true --output none
echo "Azure Monitor Agent installed on $VM."

RULE_FILE=$(mktemp)
sed "s|__WORKSPACE_ID__|$LAW_ID|" "$DIR/dcr-linux.json" > "$RULE_FILE"
az monitor data-collection rule create -g "$RG" -n "$DCR" -l "$LOC" --rule-file "$RULE_FILE" --tags $TAGS --output none
rm -f "$RULE_FILE"
DCR_ID=$(az monitor data-collection rule show -g "$RG" -n "$DCR" --query id -o tsv)
echo "Data collection rule $DCR created."

VM_ID=$(az vm show -g "$RG" -n "$VM" --query id -o tsv)
az monitor data-collection rule association create --name "dcra-$VM" \
  --rule-id "$DCR_ID" --resource "$VM_ID" --output none
echo "DCR associated with $VM. First data arrives after about 5-15 minutes."