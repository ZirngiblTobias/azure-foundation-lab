#!/usr/bin/env bash
# Restricts the lab resource group to Sweden Central with the built-in policy "Allowed locations".
# Allowed regions are defined in scripts/params-locations.json.
set -euo pipefail
RG="rg-fdlab-lab-sdc"
DIR="$(cd "$(dirname "$0")" && pwd)"
SCOPE=$(az group show -n "$RG" --query id -o tsv)
DEF=$(az policy definition list --query "[?displayName=='Allowed locations'].name | [0]" -o tsv)
az policy assignment create -n allowed-locations --display-name "Allowed locations: Sweden Central" \
  --policy "$DEF" --scope "$SCOPE" --params "@$DIR/params-locations.json" --output none
echo "Assigned: allowed-locations (swedencentral only)"