#!/usr/bin/env bash
# Vendor naoki66's package/kernel/mt76 and the unmodified subset of his airoha kernel patches into overlay/.
# Fetched files are data only. The explicit allowlist below is the only thing copied.
# Not synced (committed in overlay/ directly, see docs/kernel-patches.md): the YYH2913 upstream-PR patches
# (#27409-#27412) and the patches rebased onto the OpenWrt pin (204, 630, 9999-44, 620-drop-shared).
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
. "$REPO/upstream.lock"

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git clone -q --filter=blob:none --no-checkout "$NAOKI66_URL" "$T/src"
git -C "$T/src" cat-file -e "$NAOKI66_SHA^{commit}" 2>/dev/null || git -C "$T/src" fetch -q origin "$NAOKI66_SHA"
git -C "$T/src" sparse-checkout set package/kernel/mt76 target/linux/airoha/patches-6.18
git -C "$T/src" checkout -q --detach "$NAOKI66_SHA"

mkdir -p "$REPO/overlay/package/kernel/mt76"
rsync -a --delete "$T/src/package/kernel/mt76/" "$REPO/overlay/package/kernel/mt76/"

KERNEL_PATCHES="
130-mtd-spinand-esmt-add-F50L2G41XA-compatible-override.patch
140-mtd-nand-ecc-mtk-add-Airoha-EN7581-support.patch
141-mtd-rawnand-mtk-add-Airoha-EN7581-support.patch
142-arm64-dts-airoha-add-EN7581-parallel-NAND-nodes.patch
200-watchdog-airoha-default-28s.patch
205-pinctrl-airoha-an7581-split-pon-tx-disable-gpio.patch
206-pinctrl-airoha-an7583-split-pon-tx-disable-gpio.patch
310-11-net-airoha-disconnect-PHY-after-QDMA-teardown.patch
403-nvmem-airoha-add-an7583-efuse.patch
608-net-pcs-airoha-add-AN7581-PON-line-modes.patch
621-net-pcs-airoha-AN7581-avoid-resetting-TXPCS-on-link-up.patch
624-net-pcs-airoha-fix-TXPLL-regmap-fields.patch
743-net-phy-realtek-restore-optional-RTK-SerDes-patch.patch
744-net-phy-realtek-reapply-RTK-SerDes-after-aneg.patch
745-net-pcs-airoha-extend-manual-rx-calib-to-E2-silicon.patch
747-02-net-phy-realtek-report-actual-RTL826x-autonegotiated-speed.patch
747-net-phy-realtek-add-RTL8261-USXGMII-inband-control.patch
926-net-airoha-npu-bound-mailbox-wait.patch
927-net-airoha-select-NBQ-for-PPE-egress-on-external-SerDes.patch
928-01-net-airoha-npu-attach-coherent-pool.patch
928-02-dt-bindings-net-airoha-npu-dma-pool.patch
929-03-phy-airoha-match-vendor-IDAC-coarse-search-and-log-lock.patch
929-net-airoha-refill-RX-rings-with-no-host-descriptors.patch
939-net-airoha-npu-validate-wlan-tx-bufid-reservation.patch
950-PCI-mediatek-gen3-configure-EN7581-link-and-order-dual-HIF-PERST.patch
951-phy-airoha-preserve-pcie-mode-during-usb3-calibration.patch
980-revert-fraglist-gro-by-default.patch
990-01-smartrg-netfilter-nf_flow_table-invalidate-flows-on-bridge-FDB-roaming.patch
990-02-netfilter-invalidate-flows-on-station-path-changes.patch
9999-40-net-airoha-export-existing-hardware-ethtool-stats.patch
9999-42-net-macvlan-add-ndo-fill-forward-path.patch
"
KP=target/linux/airoha/patches-6.18
mkdir -p "$REPO/overlay/$KP"
for p in $KERNEL_PATCHES; do cp "$T/src/$KP/$p" "$REPO/overlay/$KP/$p"; done
