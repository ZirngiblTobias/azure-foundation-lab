#!/usr/bin/env bash
# Creates three Entra ID groups and assigns least-privilege roles on the lab resource group.
set -euo pipefail

RG="rg-fdlab-lab-sdc"
SCOPE=$(az group show -n "$RG" --query id -o tsv)

assign () {  # $1 group name, $2 role
  GID=$(az ad group list --display-name "$1" --query "[0].id" -o tsv)
  if [ -z "$GID" ]; then
    GID=$(az ad group create --display-name "$1" --mail-nickname "$1" --query id -o tsv)
    echo "Group $1 created, waiting 30 s for directory replication ..."
    sleep 30
  fi
  az role assignment create --assignee-object-id "$GID" --assignee-principal-type Group \
    --role "$2" --scope "$SCOPE" --output none
  echo "Assigned: $1 -> $2"
}

assign grp-fdlab-readers   "Reader"
assign grp-fdlab-operators "Virtual Machine Contributor"
assign grp-fdlab-netadmins "Network Contributor"