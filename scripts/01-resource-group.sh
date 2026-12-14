#!/usr/bin/env bash
# Creates the lab resource group in Sweden Central with the required tags.
set -euo pipefail
RG="rg-fdlab-lab-sdc"; LOC="swedencentral"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"
az group create -n "$RG" -l "$LOC" --tags $TAGS --output none
echo "Resource group $RG ready in $LOC."