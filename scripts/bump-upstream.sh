#!/usr/bin/env bash
# Usage: bump-upstream.sh <openwrt-sha> [FEED_<NAME>_SHA=<sha> ...]. All shas are 40 hex.
# Rewrites only OPENWRT_SHA= and the named FEED_*_SHA= lines of upstream.lock; nothing is written on bad input.
set -euo pipefail
LOCK=${LOCK:-$(cd "$(dirname "$0")/.." && pwd)/upstream.lock}
usage() { echo "usage: bump-upstream.sh <40-hex-sha> [FEED_<NAME>_SHA=<40-hex-sha> ...]" >&2; exit 1; }
hex40() { case "$1" in *[!0-9a-f]*|"") return 1;; esac; [ "${#1}" = 40 ]; }
[ $# -ge 1 ] || usage
pairs=("OPENWRT_SHA=$1"); shift
for a in "$@"; do
  case "$a" in FEED_[A-Z0-9]*_SHA=*) ;; *) usage;; esac
  grep -q "^${a%%=*}=" "$LOCK" || { echo "not in lock: ${a%%=*}" >&2; exit 1; }
  pairs+=("$a")
done
for p in "${pairs[@]}"; do hex40 "${p#*=}" || usage; done
cp "$LOCK" "$LOCK.new"
for p in "${pairs[@]}"; do
  sed "s/^${p%%=*}=.*/$p/" "$LOCK.new" > "$LOCK.new2" && mv "$LOCK.new2" "$LOCK.new"
done
mv "$LOCK.new" "$LOCK"
