#!/usr/bin/env bash
# Tag governance on the lab resource group:
#  1) Modify: resources inherit project/owner/env from the resource group if a tag is missing
#     (covers resources that cannot be tagged at creation, e.g. VM extensions).
#  2) Deny: resources with an env tag other than "lab" are rejected.
# See docs/adr/0003-tag-governance.md for the reasoning.
set -euo pipefail
RG="rg-fdlab-lab-sdc"; LOC="swedencentral"
SCOPE=$(az group show -n "$RG" --query id -o tsv)

def_id () { az policy definition list --query "[?displayName=='$1'].name | [0]" -o tsv; }
INHERIT=$(def_id "Inherit a tag from the resource group if missing")
REQUIRE=$(def_id "Require a tag and its value on resources")

# Make sure the resource group itself carries the required tags (merge, keep existing ones)
az tag update --resource-id "$SCOPE" --operation Merge \
  --tags project=foundation-lab owner="${OWNER:-TZ}" env=lab --output none
echo "Resource group tags verified."

for TAG in project owner env; do
  az policy assignment create -n "inherit-tag-$TAG" \
    --display-name "Inherit tag '$TAG' from resource group" \
    --policy "$INHERIT" --scope "$SCOPE" --params "{\"tagName\":{\"value\":\"$TAG\"}}" \
    --mi-system-assigned --location "$LOC" --role Contributor --identity-scope "$SCOPE" --output none
  echo "Assigned: inherit-tag-$TAG (Modify)"
done

az policy assignment create -n require-env-lab --display-name "Require tag env=lab on resources" \
  --policy "$REQUIRE" --scope "$SCOPE" \
  --params '{"tagName":{"value":"env"},"tagValue":{"value":"lab"}}' --output none
echo "Assigned: require-env-lab (Deny)"
echo "Note: policy assignments can take up to 30 minutes to take effect."