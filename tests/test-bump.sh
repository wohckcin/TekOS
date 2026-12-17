#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
S=$HERE/../scripts/bump-upstream.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
new=0123456789abcdef0123456789abcdef01234567
f1=1111111111111111111111111111111111111111
f2=2222222222222222222222222222222222222222
pins='^(OPENWRT_SHA|FEED_PACKAGES_SHA|FEED_LUCI_SHA)='

cp "$HERE/../upstream.lock" "$T/lock"
LOCK=$T/lock bash "$S" "$new" FEED_PACKAGES_SHA=$f1 FEED_LUCI_SHA=$f2
assert_eq "OPENWRT_SHA=$new" "$(grep '^OPENWRT_SHA=' "$T/lock")" "sha line"
assert_eq "FEED_PACKAGES_SHA=$f1" "$(grep '^FEED_PACKAGES_SHA=' "$T/lock")" "packages line"
assert_eq "FEED_LUCI_SHA=$f2" "$(grep '^FEED_LUCI_SHA=' "$T/lock")" "luci line"
assert_eq "$(grep -Ev "$pins" "$HERE/../upstream.lock")" "$(grep -Ev "$pins" "$T/lock")" "other lines byte-identical"
assert_eq "$(wc -l < "$HERE/../upstream.lock")" "$(wc -l < "$T/lock")" "line count"
# OpenWrt-only bump leaves every feed pin alone
cp "$HERE/../upstream.lock" "$T/lock3"; LOCK=$T/lock3 bash "$S" "$new"
assert_eq "$(grep -v '^OPENWRT_SHA=' "$HERE/../upstream.lock")" "$(grep -v '^OPENWRT_SHA=' "$T/lock3")" "feeds untouched"

cp "$HERE/../upstream.lock" "$T/lock2"
chk() { # args to bump-upstream.sh; must exit 1 and leave the lock unchanged
  local rc=0; LOCK=$T/lock2 bash "$S" "$@" 2>/dev/null || rc=$?
  assert_eq 1 "$rc" "bad input '$*' exit"
  cmp -s "$HERE/../upstream.lock" "$T/lock2" || fail "lock changed for '$*'"
}
for bad in abc "${new}0" "${new%?}Z" ""; do chk "$bad"; done
chk "$new" FEED_LUCI_SHA=abc
chk "$new" FEED_LUCI_SHA="${f1}0"
chk "$new" FEED_PACKAGES_SHA=$f1 FEED_LUCI_SHA="${f2%?}Z"   # valid pair first: still no partial write
chk "$new" FEED_NOPE_SHA=$f1
chk "$new" OPENWRT_URL=$f1

# feed-heads.sh: default-branch head, `;branch` head, comments skipped
G=$T/feed; git init -q -b main "$G"
git -C "$G" -c user.name=t -c user.email=t@t commit -q --allow-empty -m a
git -C "$G" branch side; git -C "$G" -c user.name=t -c user.email=t@t commit -q --allow-empty -m b
printf 'src-git packages file://%s\nsrc-git luci file://%s;side\n#src-git targets file:///nope\n' "$G" "$G" > "$T/feeds.conf.default"
out=$(bash "$HERE/../scripts/feed-heads.sh" < "$T/feeds.conf.default")
assert_eq "FEED_PACKAGES_SHA=$(git -C "$G" rev-parse main)
FEED_LUCI_SHA=$(git -C "$G" rev-parse side)" "$out" "feed heads"
echo ok
