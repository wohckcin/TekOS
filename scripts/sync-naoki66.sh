#!/usr/bin/env bash
# Vendor naoki66's package/kernel/mt76 verbatim into overlay/. Fetched files are data only.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
. "$REPO/upstream.lock"

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git clone -q --filter=blob:none --no-checkout "$NAOKI66_URL" "$T/src"
git -C "$T/src" cat-file -e "$NAOKI66_SHA^{commit}" 2>/dev/null || git -C "$T/src" fetch -q origin "$NAOKI66_SHA"
git -C "$T/src" sparse-checkout set package/kernel/mt76
git -C "$T/src" checkout -q --detach "$NAOKI66_SHA"

mkdir -p "$REPO/overlay/package/kernel/mt76"
rsync -a --delete "$T/src/package/kernel/mt76/" "$REPO/overlay/package/kernel/mt76/"
