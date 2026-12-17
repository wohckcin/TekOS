#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
S=$HERE/../scripts/bump-upstream.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
new=0123456789abcdef0123456789abcdef01234567

cp "$HERE/../upstream.lock" "$T/lock"
LOCK=$T/lock bash "$S" "$new"
assert_eq "OPENWRT_SHA=$new" "$(grep '^OPENWRT_SHA=' "$T/lock")" "sha line"
assert_eq "$(grep -v '^OPENWRT_SHA=' "$HERE/../upstream.lock")" "$(grep -v '^OPENWRT_SHA=' "$T/lock")" "other keys untouched"
assert_eq "$(wc -l < "$HERE/../upstream.lock")" "$(wc -l < "$T/lock")" "line count"

cp "$HERE/../upstream.lock" "$T/lock2"
for bad in abc "${new}0" "${new%?}Z" ""; do
  rc=0; LOCK=$T/lock2 bash "$S" "$bad" 2>/dev/null || rc=$?
  assert_eq 1 "$rc" "bad sha '$bad' exit"
  cmp -s "$HERE/../upstream.lock" "$T/lock2" || fail "lock changed for '$bad'"
done
echo ok
