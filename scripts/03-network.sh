#!/usr/bin/env bash
set -euo pipefail

RG="rg-fdlab-lab-sdc"
LOC="swedencentral"
VNET="vnet-fdlab-lab-sdc"
TAGS="project=foundation-lab owner=${OWNER:?Bitte OWNER setzen} env=lab"

# Netz
az network vnet create -g "$RG" -n "$VNET" -l "$LOC" --address-prefixes 10.10.0.0/16 --tags $TAGS

# NSGs
for NSG in nsg-app nsg-mgmt; do
  az network nsg create -g "$RG" -n "$NSG" -l "$LOC" --tags $TAGS
  az network nsg rule create -g "$RG" --nsg-name "$NSG" -n deny-internet-inbound \
    --priority 4000 --direction Inbound --access Deny --protocol '*' \
    --source-address-prefixes Internet --source-port-ranges '*' \
    --destination-address-prefixes '*' --destination-port-ranges '*'
done

# Subnetze mit NSG
az network vnet subnet create -g "$RG" --vnet-name "$VNET" -n snet-app  --address-prefixes 10.10.1.0/24 --network-security-group nsg-app
az network vnet subnet create -g "$RG" --vnet-name "$VNET" -n snet-mgmt --address-prefixes 10.10.2.0/24 --network-security-group nsg-mgmt
