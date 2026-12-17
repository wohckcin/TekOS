#!/usr/bin/env bash
# Usage: check-image.sh <openwrt-tree>. Post-build checks on the real image; run after `build.sh build`.
set -euo pipefail
tree=${1:?usage: check-image.sh <openwrt-tree>}
bin=$tree/bin/targets/airoha/an7581
bad=0
err() { echo "check-image: $*" >&2; bad=1; }
one() { ls $1 2>/dev/null | head -n1; }   # unquoted on purpose: glob

itb=$(one "$bin/*gemtek_xr1710g-ubi*sysupgrade.itb")
if [ -z "$itb" ]; then err "sysupgrade.itb not found in $bin"; else
  # fwtool appends the metadata JSON (starts {"metadata_version":...) to the image.
  meta=$(LC_ALL=C tr -d ' \n' < "$itb" | LC_ALL=C grep -a -o '{[[:print:]]*"metadata_version"[[:print:]]*' | tail -n1 || true)
  # compat 2.0: sysupgrade matches new_supported_devices; supported_devices is one
  # string carrying the wipe-config message for 1.0 devices.
  devs=$(echo "$meta" | grep -o '"new_supported_devices":\[[^]]*\]' || true)
  case "$devs" in *'"gemtek,xr1710g-ubi"'*) ;; *) err "supported_devices lacks gemtek,xr1710g-ubi in image metadata: ${meta:-none}";; esac
  # 2.0 comes from the YYH2913 branch (XR1710G BMT/BBT guard); a change means the base moved.
  case "$meta" in *'"compat_version":"2.0"'*) ;; *) err "compat_version is not 2.0: ${meta:-none}";; esac
fi

man=$(one "$bin/*gemtek_xr1710g-ubi*.manifest")
if [ -z "$man" ]; then err "manifest not found in $bin"; else
  for p in netui luci-app-w1700k-fancontrol airoha-en7581-mt7996-npu-firmware kmod-ifb tailscale; do
    grep "^$p - " "$man" >/dev/null || err "package missing from image manifest: $p"
  done
fi

# The base ships a first-boot script that switches LuCI to Chinese; files/ neutralises it.
if grep -l 'luci.main.lang' "$tree"/build_dir/target-*/root-airoha/etc/uci-defaults/* 2>/dev/null; then
  err "a uci-defaults script still sets luci.main.lang"
fi
exit $bad
