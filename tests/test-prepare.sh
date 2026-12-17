#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
U=$T/up; mkdir -p "$U/target"
git -C "$U" init -q; git -C "$U" config uploadpack.allowFilter true; git -C "$U" config uploadpack.allowAnySHA1InWant true
echo r > "$U/README"; echo hello > "$U/target/x.txt"
# stub feeds script: records its args; feeds.conf.default as upstream ships it
mkdir -p "$U/scripts"
printf '#!/bin/sh\necho "$*" >> "$FEEDS_LOG"\n' > "$U/scripts/feeds"; chmod +x "$U/scripts/feeds"
printf 'src-git packages https://example.invalid/packages.git\nsrc-git luci https://example.invalid/luci.git\n#src-git targets https://example.invalid/t.git\n' > "$U/feeds.conf.default"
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

N=$T/netui; mkdir -p "$N/openwrt/files" "$N/openwrt/agent"
printf '%s\n' 'include stub' '$(eval $(call BuildPackage,netui))' > "$N/openwrt/Makefile"; echo f > "$N/openwrt/files/f"; echo a > "$N/openwrt/agent/a"
git -C "$N" init -q; git -C "$N" add -A
git -C "$N" -c user.name=t -c user.email=t@t commit -qm init; git -C "$N" tag v9.9.9

export FEEDS_LOG=$T/feeds.log NETUI_URL=file://$N NETUI_TAG=v9.9.9 AIROHA_APP_URL=file:///airoha.git AIROHA_APP_SHA=abc123 FEED_PACKAGES_SHA=aaa111 FEED_LUCI_SHA=bbb222
export NETUI_BUILD_CMD='mkdir -p dist && echo hi > dist/index.html'
export OPENWRT_URL=file://$U OPENWRT_SHA=$SHA OVERLAY_DIR=$OV FILES_DIR=$FL TREE_PATCHES_DIR=$TP
W=$T/work
"$HERE/../build.sh" prepare "$W"
# feeds step
[ -f "$W/netui-src/dist/index.html" ] || fail "netui dist not built"
FC=$(cat "$W/openwrt/feeds.conf")
assert_eq "src-git packages https://example.invalid/packages.git^aaa111" "$(grep '^src-git packages' <<<"$FC")" "packages pinned"
assert_eq "src-git luci https://example.invalid/luci.git^bbb222" "$(grep '^src-git luci' <<<"$FC")" "luci pinned"
rc=0; err=$(FEED_LUCI_SHA='' "$HERE/../build.sh" prepare "$W" 2>&1 >/dev/null) || rc=$?
[ "$rc" -ne 0 ] || fail "missing feed pin must fail"
assert_contains "$err" "FEED_LUCI_SHA" "missing pin named"
assert_contains "$FC" "src-link netui " "netui feed"
assert_contains "$FC" "src-git airoha file:///airoha.git^abc123" "airoha feed pinned"
assert_contains "$FC" "#src-git targets" "comments kept"
[ -f "$W/netui-feed/netui/Makefile" ] || fail "netui feed Makefile missing"
[ -f "$W/netui-feed/netui/files/f" ] || fail "netui files not linked"
[ -f "$W/netui-feed/netui/agent/a" ] || fail "netui agent not linked"
# include/scan.mk only indexes Makefiles whose own text calls BuildPackage (no include following).
grep -aqE 'call (Build/DefaultTargets|BuildPackage|BuildContainer|BuildCompose|KernelPackage)' "$W/netui-feed/netui/Makefile" || fail "feed Makefile invisible to scan.mk"
LOG=$(cat "$FEEDS_LOG")
assert_contains "$LOG" "update -a" "feeds update"
assert_contains "$LOG" "install -a -p packages" "install packages feed"
assert_contains "$LOG" "install -a -p netui" "install netui feed"
assert_contains "$LOG" "install -p airoha luci-app-airoha-fancontrol" "airoha single pkg"
case "$LOG" in *"-a -p airoha"*) fail "airoha must not be installed with -a";; esac
(cd "$T" && "$HERE/../build.sh" prepare relwork)
RL=$(grep '^src-link netui ' "$T/relwork/openwrt/feeds.conf")
case "$RL" in "src-link netui /"*) ;; *) fail "relative WORK: src-link not absolute: $RL";; esac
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
# tree dir holding only dl/ (restored cache): prepare must succeed and keep dl/
W2=$T/work2; mkdir -p "$W2/openwrt/dl"; echo cached > "$W2/openwrt/dl/pkg.tar"
"$HERE/../build.sh" prepare "$W2"
assert_eq cached "$(cat "$W2/openwrt/dl/pkg.tar")" "dl kept"
assert_eq world "$(cat "$W2/openwrt/target/x.txt")" "dl-only tree patched"
echo "PASS test-prepare"
