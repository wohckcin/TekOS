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
printf 'x\nHunk #2 FAILED at 40.\nPatch 920-foo.patch does not apply (enforce with -f)\n' > "$T/k/build.log"
out=$(bash "$S" "$T/k" abc1234); assert_contains "$out" "does not apply" "kernel patch hint"
mkdir "$T/x"; echo "../../etc/passwd" > "$T/x/failed-stage"
out=$(bash "$S" "$T/x" abc1234); assert_contains "$out" "unrecognised stage" "bad stage"
case "$out" in *root:*) fail "read outside status dir";; esac
mkdir "$T/b"; echo prepare > "$T/b/failed-stage"
{ echo 'x ``` injected'; echo '```'; echo '[evil](http://x)'; i=0; while [ $i -lt 3000 ]; do echo "patch failed: $(printf 'a%.0s' $(seq 1 400)).patch"; i=$((i+1)); done; } > "$T/b/prepare.log"
out=$(bash "$S" "$T/b" abc1234)
[ "${#out}" -lt 65536 ] || fail "body too long: ${#out}"
assert_eq 4 "$(printf '%s\n' "$out" | grep -c '^```')" "only our 4 fence lines"
echo ok
