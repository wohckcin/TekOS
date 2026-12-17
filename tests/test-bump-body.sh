#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
S=$HERE/../scripts/bump-pr-body.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

mkdir "$T/pass"; echo ok > "$T/pass/build.log"
out=$(bash "$S" "$T/pass" abc1234); assert_contains "$out" "passed" "pass body"

mkdir "$T/f"; echo prepare > "$T/f/failed-stage"
{ i=0; while [ $i -lt 80 ]; do echo "line $i"; i=$((i+1)); done; echo "patch failed: pr27037-disable-rtd2-gemtek.patch"; } > "$T/f/prepare.log"
out=$(bash "$S" "$T/f" abc1234)
assert_contains "$out" 'stage `prepare`' "stage"
assert_contains "$out" "pr27037-disable-rtd2-gemtek.patch" "patch name"
assert_contains "$out" "#27037" "pr number"
assert_contains "$out" "docs/kernel-patches.md" "doc pointer"
assert_contains "$out" "line 79" "tail kept"
case "$out" in *"line 20"*) fail "tail should be 50 lines";; esac

mkdir "$T/k"; echo build > "$T/k/failed-stage"
# Shape of `make V=s` output when scripts/patch-kernel.sh hits a bad patch (pinned include/ + scripts/).
cat > "$T/k/build.log" <<'L'
make[3]: Entering directory '/work/openwrt/target/linux'
Applying /work/openwrt/target/linux/airoha/patches-6.18/621-pr27409-npu-fix.patch using plaintext:
patching file drivers/net/ethernet/airoha/airoha_eth.c
Hunk #1 FAILED at 120.
1 out of 1 hunk FAILED -- saving rejects to file drivers/net/ethernet/airoha/airoha_eth.c.rej
Patch failed!  Please fix /work/openwrt/target/linux/airoha/patches-6.18/621-pr27409-npu-fix.patch!
make[3]: *** [Makefile:123: /work/openwrt/build_dir/target-aarch64/linux-airoha_an7581/linux-6.18/.patched] Error 1
L
out=$(bash "$S" "$T/k" abc1234)
assert_contains "$out" "A carried patch no longer applies" "patch section"
assert_contains "$out" "Patch failed!  Please fix" "capital-P patch-kernel line"
assert_contains "$out" "carried patch matches upstream PR #27409" "pr number from path"
mkdir "$T/x"; echo "../../etc/passwd" > "$T/x/failed-stage"
out=$(bash "$S" "$T/x" abc1234); assert_contains "$out" "unrecognised stage" "bad stage"
case "$out" in *root:*) fail "read outside status dir";; esac
mkdir "$T/b"; echo prepare > "$T/b/failed-stage"
{ echo 'x ``` injected'; echo '```'; echo '[evil](http://x)'; i=0; while [ $i -lt 3000 ]; do echo "patch failed: $(printf 'a%.0s' $(seq 1 400)).patch"; i=$((i+1)); done; } > "$T/b/prepare.log"
out=$(bash "$S" "$T/b" abc1234)
[ "${#out}" -lt 65536 ] || fail "body too long: ${#out}"
assert_eq 4 "$(printf '%s\n' "$out" | grep -c '^```')" "only our 4 fence lines"
echo ok
