#!/usr/bin/env bash
# Removes the complete lab: the Log Analytics workspace (permanently, so the name can be reused),
# the resource group with all resources and policy assignments, and the Entra ID groups.
# Not removed: the budget on the billing account and the subscription-wide NetworkWatcherRG.
# Usage: bash scripts/99-cleanup.sh [--yes]
set -euo pipefail
RG="rg-fdlab-lab-sdc"; LAW="log-fdlab-lab-sdc"
ENTRA_GROUPS=(grp-fdlab-readers grp-fdlab-operators grp-fdlab-netadmins)

if [ "${1:-}" != "--yes" ]; then
  read -r -p "This deletes $RG and all lab resources. Type the resource group name to confirm: " ANSWER
  [ "$ANSWER" = "$RG" ] || { echo "Aborted."; exit 1; }
fi

SECONDS=0
if [ "$(az group exists -n "$RG")" = "true" ]; then
  if az monitor log-analytics workspace show -g "$RG" -n "$LAW" --output none 2>/dev/null; then
    az monitor log-analytics workspace delete -g "$RG" -n "$LAW" --force true --yes --output none
    echo "Workspace $LAW deleted permanently."
  fi
  echo "Deleting resource group $RG (this takes several minutes) ..."
  az group delete -n "$RG" --yes
  echo "Resource group $RG deleted."
else
  echo "Resource group $RG does not exist, skipping."
fi

for G in "${ENTRA_GROUPS[@]}"; do
  GID=$(az ad group list --display-name "$G" --query "[0].id" -o tsv)
  if [ -n "$GID" ]; then
    az ad group delete --group "$GID"
    echo "Group $G deleted."
  else
    echo "Group $G not found, skipping."
  fi
done
echo "Cleanup finished in $((SECONDS / 60)) min $((SECONDS % 60)) s."