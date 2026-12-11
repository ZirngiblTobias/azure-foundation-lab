#!/usr/bin/env bash
# Removes the outbound public IP from the lab VM to avoid hourly IP charges between sessions.
# Recreate it with scripts/04b-outbound.sh before the next session
# (outbound access is needed for apt and the Azure Monitor Agent).
set -euo pipefail
RG="rg-fdlab-lab-sdc"
NIC=$(az vm show -g "$RG" -n vm-fdlab-01 --query "networkProfile.networkInterfaces[0].id" -o tsv | xargs basename)
IPCONFIG=$(az network nic show -g "$RG" -n "$NIC" --query "ipConfigurations[0].name" -o tsv)
az network nic ip-config update -g "$RG" --nic-name "$NIC" -n "$IPCONFIG" --remove publicIpAddress --output none
az network public-ip delete -g "$RG" -n pip-vm-fdlab-01
echo "Outbound public IP removed from $NIC."