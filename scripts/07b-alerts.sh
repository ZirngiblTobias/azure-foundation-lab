#!/usr/bin/env bash
# Creates an e-mail action group and two log search alert rules on the lab workspace:
# more than 5 failed SSH logins in 15 minutes, and less than 15 % free space on "/".
# The e-mail address comes from ALERT_EMAIL and is never stored in the repository.
# Query validation is skipped so the script also works on a fresh workspace without data.
set -euo pipefail
: "${ALERT_EMAIL:?Set ALERT_EMAIL first, e.g. ALERT_EMAIL=you@example.com bash scripts/07b-alerts.sh}"
RG="rg-fdlab-lab-sdc"; LAW="log-fdlab-lab-sdc"
TAGS="project=foundation-lab owner=${OWNER:-TZ} env=lab"
DIR="$(cd "$(dirname "$0")/.." && pwd)/monitoring"
LAW_ID=$(az monitor log-analytics workspace show -g "$RG" -n "$LAW" --query id -o tsv)

az monitor action-group create -g "$RG" -n ag-fdlab-email --short-name fdlab \
  --action email owner "$ALERT_EMAIL" --tags $TAGS --output none
AG_ID=$(az monitor action-group show -g "$RG" -n ag-fdlab-email --query id -o tsv)
echo "Action group ag-fdlab-email created."

az monitor scheduled-query create -g "$RG" -n alert-ssh-failed-logins --scopes "$LAW_ID" \
  --description "More than 5 failed SSH logins within 15 minutes" \
  --condition "count 'FailedSsh' > 5" \
  --condition-query FailedSsh="$(tr '\n' ' ' < "$DIR/failed-ssh.kql")" \
  --skip-query-validation true \
  --evaluation-frequency 15m --window-size 15m --severity 2 \
  --action-groups "$AG_ID" --tags $TAGS --output none
echo "Alert rule alert-ssh-failed-logins created."

az monitor scheduled-query create -g "$RG" -n alert-low-disk-space --scopes "$LAW_ID" \
  --description "Less than 15 % free space on the root filesystem" \
  --condition "avg CounterValue from 'LowDisk' < 15" \
  --condition-query LowDisk="$(tr '\n' ' ' < "$DIR/low-disk.kql")" \
  --skip-query-validation true \
  --evaluation-frequency 15m --window-size 15m --severity 1 \
  --action-groups "$AG_ID" --tags $TAGS --output none
echo "Alert rule alert-low-disk-space created."