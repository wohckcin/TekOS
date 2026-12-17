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
  case "$meta" in *'"supported_devices":["gemtek,xr1710g-ubi","gemtek,xr1710g"]'*) ;; *) err "supported_devices wrong or missing in image metadata: ${meta:-none}";; esac
  case "$meta" in *'"compat_version":"1.0"'*) ;; *) err "compat_version is not 1.0: ${meta:-none}";; esac
fi

man=$(one "$bin/*gemtek_xr1710g-ubi*.manifest")
if [ -z "$man" ]; then err "manifest not found in $bin"; else
  for p in netui luci-app-airoha-fancontrol kmod-ifb tailscale; do
    grep "^$p - " "$man" >/dev/null || err "package missing from image manifest: $p"
  done
fi

if ! cat "$tree"/build_dir/target-*/root-airoha/etc/modules.d/* 2>/dev/null | grep '^mt7996e .*npu_single_hif=0' >/dev/null; then
  err "npu_single_hif=0 not set for mt7996e in modules.d"
fi
exit $bad
