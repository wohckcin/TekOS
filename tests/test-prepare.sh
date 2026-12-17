#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
U=$T/up; mkdir -p "$U/target"
git -C "$U" init -q
echo r > "$U/README"; echo hello > "$U/target/x.txt"
git -C "$U" add -A
git -C "$U" -c user.name=t -c user.email=t@t commit -qm init
SHA=$(git -C "$U" rev-parse HEAD)

OV=$T/ov; mkdir -p "$OV/new" "$OV/keep"
echo n > "$OV/new/file.txt"; echo kernelpatch > "$OV/keep/x.patch"
TP=$T/tp; mkdir -p "$TP"
cat > "$TP/a.patch" <<'P'
--- a/target/x.txt
+++ b/target/x.txt
@@ -1 +1 @@
-hello
+world
P

export OPENWRT_URL=$U OPENWRT_SHA=$SHA OVERLAY_DIR=$OV TREE_PATCHES_DIR=$TP
W=$T/work
"$HERE/../build.sh" prepare "$W"
[ -f "$W/openwrt/new/file.txt" ] || fail "overlay file missing"
[ -f "$W/openwrt/keep/x.patch" ] || fail "overlay .patch not copied"
[ ! -e "$W/openwrt/a.patch" ] || fail "tree patch leaked into tree"
assert_eq world "$(cat "$W/openwrt/target/x.txt")" "patched"

"$HERE/../build.sh" prepare "$W"
assert_eq world "$(cat "$W/openwrt/target/x.txt")" "re-run"

cat > "$TP/b.patch" <<'P'
--- a/target/x.txt
+++ b/target/x.txt
@@ -1 +1 @@
-nomatch
+x
P
rc=0; err=$("$HERE/../build.sh" prepare "$W" 2>&1 >/dev/null) || rc=$?
[ "$rc" -ne 0 ] || fail "expected non-zero exit"
assert_contains "$err" "patch failed: b.patch" "stderr"
echo "PASS test-prepare"
