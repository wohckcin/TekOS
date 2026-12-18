#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
CHK=$HERE/../scripts/check-config.sh
G=$HERE/fixtures/good.config
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

run() { rc=0; out=$("$CHK" "$1" 2>&1) || rc=$?; }

run "$G"; assert_eq 0 "$rc" "good exit"

grep -vx 'CONFIG_PACKAGE_tailscale=y' "$G" > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "missing exit"
assert_contains "$out" "missing: CONFIG_PACKAGE_tailscale" "missing msg"

{ cat "$G"; echo CONFIG_PACKAGE_owut=y; } > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "forbidden exit"
assert_contains "$out" "forbidden: CONFIG_PACKAGE_owut" "forbidden msg"

sed 's/^CONFIG_PACKAGE_kmod-ifb=y$/CONFIG_PACKAGE_kmod-ifb=m/' "$G" > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "=m exit"
assert_contains "$out" "missing: CONFIG_PACKAGE_kmod-ifb" "=m msg"

# anchoring: kmod-ifb2=y must not satisfy kmod-ifb
sed 's/^CONFIG_PACKAGE_kmod-ifb=y$/CONFIG_PACKAGE_kmod-ifb2=y/' "$G" > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "prefix exit"

# a base device package left selected (default y) must fail
sed 's/^# CONFIG_PACKAGE_luci-app-mlo is not set$/CONFIG_PACKAGE_luci-app-mlo=y/' "$G" > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "device extra exit"
assert_contains "$out" "forbidden: CONFIG_PACKAGE_luci-app-mlo" "device extra msg"

{ cat "$G"; echo CONFIG_PACKAGE_owut=m; } > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "forbidden =m exit"

# the local netui feed has no upstream repo: enabled, apk update 404s on it
{ cat "$G"; echo CONFIG_FEED_netui=y; } > "$T/c"
run "$T/c"; assert_eq 1 "$rc" "netui feed exit"
assert_contains "$out" "forbidden: CONFIG_FEED_netui" "netui feed msg"

run "$T/nonexistent"; assert_eq 2 "$rc" "absent file exit"
echo "PASS test-check-config"
