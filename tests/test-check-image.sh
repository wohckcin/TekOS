#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
S=$HERE/../scripts/check-image.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# mk <dir> [devices-json] [compat]: fake built tree
mk() {
  local t=$1 dev=${2:-'["gemtek,xr1710g-ubi","gemtek,xr1710g"]'} compat=${3:-1.0}
  local bin=$t/bin/targets/airoha/an7581 mods=$t/build_dir/target-aarch64_musl/root-airoha/etc/modules.d
  mkdir -p "$bin" "$mods"
  { printf 'FITDATA\000\001binary'; printf '{"metadata_version":"1.1","compat_version":"%s","supported_devices":%s,"version":{"dist":"OpenWrt","version":"SNAPSHOT","revision":"r1","target":"airoha/an7581","board":"gemtek_xr1710g-ubi"}}' "$compat" "$dev"; } > "$bin/openwrt-airoha-an7581-gemtek_xr1710g-ubi-squashfs-sysupgrade.itb"
  printf 'netui - 0.7.0\nluci-app-airoha-fancontrol - 1\nkmod-ifb - 6.18\ntailscale - 1.80\nbusybox - 1\n' > "$bin/openwrt-airoha-an7581-gemtek_xr1710g-ubi.manifest"
  echo "mt7996e npu_single_hif=0" > "$mods/mt76-mt7996e"
}
run() { rc=0; out=$(bash "$S" "$1" 2>&1) || rc=$?; }

mk "$T/ok"; run "$T/ok"; assert_eq 0 "$rc" "good tree: $out"

mk "$T/dev" '["gemtek,xr1710g-ubi"]'; run "$T/dev"; assert_eq 1 "$rc" "missing legacy device"; assert_contains "$out" supported_devices "dev msg"
mk "$T/cv" '["gemtek,xr1710g-ubi","gemtek,xr1710g"]' 2.0; run "$T/cv"; assert_eq 1 "$rc" "compat"; assert_contains "$out" compat_version "compat msg"
mk "$T/pk"; sed -i.bak '/tailscale/d' "$T"/pk/bin/targets/airoha/an7581/*.manifest; run "$T/pk"; assert_eq 1 "$rc" "missing pkg"; assert_contains "$out" "tailscale" "pkg msg"
mk "$T/mod"; echo "mt7996e" > "$T"/mod/build_dir/target-*/root-airoha/etc/modules.d/mt76-mt7996e; run "$T/mod"; assert_eq 1 "$rc" "modparam"; assert_contains "$out" npu_single_hif "mod msg"
echo ok
