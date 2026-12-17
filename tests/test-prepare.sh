#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
U=$T/up; mkdir -p "$U/target"
git -C "$U" init -q; git -C "$U" config uploadpack.allowFilter true; git -C "$U" config uploadpack.allowAnySHA1InWant true
echo r > "$U/README"; echo hello > "$U/target/x.txt"
git -C "$U" add -A
git -C "$U" -c user.name=t -c user.email=t@t commit -qm init
SHA=$(git -C "$U" rev-parse HEAD)

OV=$T/ov; mkdir -p "$OV/new" "$OV/keep"
echo n > "$OV/new/file.txt"; echo kernelpatch > "$OV/keep/x.patch"
FL=$T/fl; mkdir -p "$FL/etc/uci-defaults"; echo boot > "$FL/etc/uci-defaults/90-x"
TP=$T/tp; mkdir -p "$TP"
cat > "$TP/a.patch" <<'P'
--- a/target/x.txt
+++ b/target/x.txt
@@ -1 +1 @@
-hello
+world
P

export OPENWRT_URL=file://$U OPENWRT_SHA=$SHA OVERLAY_DIR=$OV FILES_DIR=$FL TREE_PATCHES_DIR=$TP
W=$T/work
"$HERE/../build.sh" prepare "$W"
[ -f "$W/openwrt/new/file.txt" ] || fail "overlay file missing"
[ -f "$W/openwrt/keep/x.patch" ] || fail "overlay .patch not copied"
[ -f "$W/openwrt/files/etc/uci-defaults/90-x" ] || fail "files/ not copied to openwrt/files"
[ ! -e "$W/openwrt/a.patch" ] || fail "tree patch leaked into tree"
assert_eq world "$(cat "$W/openwrt/target/x.txt")" "patched"

"$HERE/../build.sh" prepare "$W"
assert_eq world "$(cat "$W/openwrt/target/x.txt")" "re-run"
# stale files/ entries are removed on re-prepare
echo stale > "$W/openwrt/files/stale"
"$HERE/../build.sh" prepare "$W"
[ ! -e "$W/openwrt/files/stale" ] || fail "stale files/ entry survived"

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
# missing TREE_PATCHES_DIR / OVERLAY_DIR must fail
rc=0; TREE_PATCHES_DIR=$T/nope "$HERE/../build.sh" prepare "$W" >/dev/null 2>&1 || rc=$?
[ "$rc" -ne 0 ] || fail "missing TREE_PATCHES_DIR should fail"
rc=0; OVERLAY_DIR=$T/nope "$HERE/../build.sh" prepare "$W" >/dev/null 2>&1 || rc=$?
[ "$rc" -ne 0 ] || fail "missing OVERLAY_DIR should fail"

# SHA bump after first prepare: new upstream commit must be fetched
rm "$TP/b.patch"
echo more > "$U/target/y.txt"; git -C "$U" add -A
git -C "$U" -c user.name=t -c user.email=t@t commit -qm second
OPENWRT_SHA=$(git -C "$U" rev-parse HEAD) "$HERE/../build.sh" prepare "$W"
[ -f "$W/openwrt/target/y.txt" ] || fail "new SHA not checked out"
echo "PASS test-prepare"
