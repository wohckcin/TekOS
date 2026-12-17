#!/usr/bin/env bash
# Usage: check-config.sh <.config>; exit 1 listing missing/forbidden symbols.
set -euo pipefail
[ -f "${1:-}" ] || { echo "usage: check-config.sh <.config>" >&2; exit 2; }
DIR=$(cd "$(dirname "$0")" && pwd)
rc=0
while IFS= read -r s || [ -n "$s" ]; do
  [ -n "$s" ] || continue
  grep -qFx "$s=y" "$1" || { echo "missing: $s"; rc=1; }
done < "$DIR/required-packages.txt"
while IFS= read -r s || [ -n "$s" ]; do
  [ -n "$s" ] || continue
  if grep -q "^$s=" "$1"; then echo "forbidden: $s"; rc=1; fi
done < "$DIR/forbidden-packages.txt"
exit $rc
