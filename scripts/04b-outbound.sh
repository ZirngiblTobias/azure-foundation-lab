#!/usr/bin/env bash
# Adds outbound internet access to the lab VM via a Standard public IP.
# Inbound traffic from the internet stays blocked by the subnet NSG (deny-internet-inbound).
# See docs/adr/0001-network-design.md for the reasoning.
set -euo pipefail

RG="rg-fdlab-lab-sdc"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"

az network public-ip create -g "$RG" -n pip-vm-fdlab-01 --sku Standard \
  --allocation-method Static --tags $TAGS --output none

NIC=$(az vm show -g "$RG" -n vm-fdlab-01 --query "networkProfile.networkInterfaces[0].id" -o tsv | xargs basename)
IPCONFIG=$(az network nic show -g "$RG" -n "$NIC" --query "ipConfigurations[0].name" -o tsv)

az network nic ip-config update -g "$RG" --nic-name "$NIC" -n "$IPCONFIG" \
  --public-ip-address pip-vm-fdlab-01 --output none

echo "Outbound public IP attached to $NIC ($IPCONFIG)."