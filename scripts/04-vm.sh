#!/usr/bin/env bash
# Creates the lab Linux VM (Arm64, Standard_B2pts_v2): no public IP, no NIC-level NSG
# (the subnet NSG applies), SSH key authentication only, 64 GB Premium SSD (P6)
# to stay within the free tier. Disk and NIC are deleted together with the VM.
set -euo pipefail

RG="rg-fdlab-lab-sdc"
LOC="swedencentral"
VNET="vnet-fdlab-lab-sdc"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"
SSH_PUB="${SSH_PUB:-$HOME/.ssh/azlab_ed25519.pub}"

az vm create -g "$RG" -n vm-fdlab-01 -l "$LOC" \
  --image Canonical:ubuntu-24_04-lts:server-arm64:latest --size Standard_B2pts_v2 \
  --vnet-name "$VNET" --subnet snet-app \
  --public-ip-address "" --nsg "" \
  --admin-username azureuser --ssh-key-values "$SSH_PUB" \
  --os-disk-size-gb 64 --storage-sku Premium_LRS \
  --os-disk-delete-option Delete --nic-delete-option Delete \
  --tags $TAGS

echo "VM vm-fdlab-01 created. Remember to deallocate it after each session."