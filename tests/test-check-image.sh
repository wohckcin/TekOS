#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
S=$HERE/../scripts/check-image.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# mk <dir> [devices-json] [compat]: fake built tree
mk() {
  local t=$1 dev=${2:-'["gemtek,xr1710g-ubi","econet,xr1710g-ubi"]'} compat=${3:-2.0}
  local bin=$t/bin/targets/airoha/an7581 ud=$t/build_dir/target-aarch64_musl/root-airoha/etc/uci-defaults
  mkdir -p "$bin" "$ud"
  { printf 'FITDATA\000\001binary'; printf '{"metadata_version":"1.1","compat_version":"%s","new_supported_devices":%s,"supported_devices":["gemtek,xr1710g-ubi econet,xr1710g-ubi - Image version mismatch: image 2.0, device 1.0."],"version":{"dist":"OpenWrt","version":"SNAPSHOT","revision":"r1","target":"airoha/an7581","board":"gemtek_xr1710g-ubi"}}' "$compat" "$dev"; } > "$bin/openwrt-airoha-an7581-gemtek_xr1710g-ubi-squashfs-sysupgrade.itb"
  printf 'netui - 0.7.0\nluci-app-w1700k-fancontrol - 1\nairoha-en7581-mt7996-npu-firmware - 1\nkmod-ifb - 6.18\ntailscale - 1.80\nbusybox - 1\n' > "$bin/openwrt-airoha-an7581-gemtek_xr1710g-ubi.manifest"
  printf '#!/bin/sh\nexit 0\n' > "$ud/zz-xr1710g-luci-language-v2"
}
run() { rc=0; out=$(bash "$S" "$1" 2>&1) || rc=$?; }

mk "$T/ok"; run "$T/ok"; assert_eq 0 "$rc" "good tree: $out"

mk "$T/ubi" '["gemtek,xr1710g","econet,xr1710g-ubi"]'; run "$T/ubi"; assert_eq 1 "$rc" "missing -ubi device"; assert_contains "$out" "lacks gemtek,xr1710g-ubi" "ubi msg"
mk "$T/cv" '["gemtek,xr1710g-ubi"]' 1.0; run "$T/cv"; assert_eq 1 "$rc" "compat"; assert_contains "$out" compat_version "compat msg"
mk "$T/pk"; sed -i.bak '/tailscale/d' "$T"/pk/bin/targets/airoha/an7581/*.manifest; run "$T/pk"; assert_eq 1 "$rc" "missing pkg"; assert_contains "$out" "tailscale" "pkg msg"
mk "$T/lang"; printf "uci -q set luci.main.lang='zh_cn'\n" > "$T"/lang/build_dir/target-aarch64_musl/root-airoha/etc/uci-defaults/zz-xr1710g-luci-language-v3; run "$T/lang"; assert_eq 1 "$rc" "lang"; assert_contains "$out" luci.main.lang "lang msg"
echo ok
