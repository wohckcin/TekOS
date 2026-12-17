#!/usr/bin/env bash
# Usage: bump-upstream.sh <40-hex-sha>. Rewrites only the OPENWRT_SHA= line of upstream.lock.
set -euo pipefail
LOCK=${LOCK:-$(cd "$(dirname "$0")/.." && pwd)/upstream.lock}
case "${1:-}" in
  *[!0-9a-f]*|"") echo "usage: bump-upstream.sh <40-hex-sha>" >&2; exit 1 ;;
esac
[ "${#1}" = 40 ] || { echo "usage: bump-upstream.sh <40-hex-sha>" >&2; exit 1; }
sed "s/^OPENWRT_SHA=.*/OPENWRT_SHA=$1/" "$LOCK" > "$LOCK.new" && mv "$LOCK.new" "$LOCK"
