#!/usr/bin/env bash
# Usage: ci-stages.sh <WORK> <status-dir>. Runs every build stage and image checks, logging to
# <status-dir>/<stage>.log; on failure writes <status-dir>/failed-stage and exits 1.
set -uo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
work=$1 st=$2
mkdir -p "$st"; rm -f "$st/failed-stage"
for s in prepare config build; do
  "$R/build.sh" "$s" "$work" 2>&1 | tee "$st/$s.log"
  [ "${PIPESTATUS[0]}" = 0 ] || { echo "$s" > "$st/failed-stage"; exit 1; }
done
"$R/scripts/check-image.sh" "$work/openwrt" 2>&1 | tee "$st/check-image.log"
[ "${PIPESTATUS[0]}" = 0 ] || { echo check-image > "$st/failed-stage"; exit 1; }
