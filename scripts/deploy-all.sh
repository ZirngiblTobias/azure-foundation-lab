#!/usr/bin/env bash
# Rebuilds the complete lab by running all numbered scripts in order and reports the duration.
# Skips 04c (removes outbound access between sessions) and 99 (cleanup).
# Requires: az login, SSH public key (SSH_PUB, default ~/.ssh/azlab_ed25519.pub), ALERT_EMAIL.
set -euo pipefail
export LC_ALL=C   # stable sort order: 02 < 02b < 03 < 04 < 04b < 05 ...
: "${ALERT_EMAIL:?Set ALERT_EMAIL first, e.g. ALERT_EMAIL=you@example.com bash scripts/deploy-all.sh}"
cd "$(dirname "$0")/.."

SECONDS=0
for S in scripts/[0-9]*.sh; do
  case "$(basename "$S")" in 04c-*|99-*) continue ;; esac
  echo "=== $(basename "$S")  [$((SECONDS / 60)) min $((SECONDS % 60)) s] ==="
  bash "$S"
done
echo "Lab deployed in $((SECONDS / 60)) min $((SECONDS % 60)) s."