#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
CHK=$HERE/../scripts/check-ubi-size.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

for v in 2.0 1.0; do dtc -I dts -O dtb -o "$T/$v.dtb" "$HERE/fixtures/ubi-$v.dts" 2>/dev/null; done

rc=0; out=$(bash "$CHK" "$T/2.0.dtb" 2>&1) || rc=$?; assert_eq 0 "$rc" "ubi 2.0 exit"
rc=0; out=$(bash "$CHK" "$T/1.0.dtb" 2>&1) || rc=$?; assert_eq 1 "$rc" "ubi 1.0 exit"
assert_contains "$out" "expected <0x700000 0x1b700000>" "ubi 1.0 msg"
assert_contains "$out" "ubi reg is <0x700000 0x1f700000>" "ubi 1.0 actual"
rc=0; out=$(bash "$CHK" "$T/missing.dtb" 2>&1) || rc=$?; assert_eq 2 "$rc" "missing file exit"
echo ok
