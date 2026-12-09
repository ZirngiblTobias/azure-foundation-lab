#!/usr/bin/env bash
# Deploys Azure Bastion (Developer SKU) for browser-based SSH access to the lab VM.
# Developer SKU is free, needs no public IP and no AzureBastionSubnet, and supports
# one connection at a time. See docs/adr/0002-vm-access.md for the reasoning.
set -euo pipefail
RG="rg-fdlab-lab-sdc"; LOC="swedencentral"; VNET="vnet-fdlab-lab-sdc"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"

# Bastion Developer reaches the VM from the Azure platform address 168.63.129.16.
# Allow SSH from that address only, and only into the app subnet.
az network nsg rule create -g "$RG" --nsg-name nsg-app -n allow-bastion-dev-ssh \
 --priority 100 --direction Inbound --access Allow --protocol Tcp \
  --source-address-prefixes 168.63.129.16 --source-port-ranges '*' \
  --destination-address-prefixes 10.10.1.0/24 --destination-port-ranges 22 --output none
echo "NSG rule allow-bastion-dev-ssh created on nsg-app."

az network bastion create -g "$RG" -n bas-fdlab-lab-sdc -l "$LOC" \
 --sku Developer --vnet-name "$VNET" --tags $TAGS --output none
 echo "Bastion Developer bas-fdlab-lab-sdc deployed for $VNET."
 