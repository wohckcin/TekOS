# Kernel patches for the XR1710G (airoha, kernel 6.18.68)

Directory: `overlay/target/linux/airoha/patches-6.18/` (merged by name with upstream's own airoha patches).
Pin: OpenWrt `3bff3809f0dfe21d480188157b0b9213deff0799`. naoki66 source: `995de509c3cfe00c4880a7761b88cb1d964c8dbd`.

Policy ("rebase core"): carry every naoki66 patch that applies cleanly on the pin, take the 10G PCS fixes from
YYH2913's open upstream PRs (#27409 to #27412) where they cover naoki's code, and drop the PON and PPE-offload series.
Patches for hardware the XR1710G does not have are dropped too (owner decision 2026-12-17, see Dropped): upstream
OpenWrt already supports the board as `gemtek_xr1710g-ubi`, so naoki66's patches are fixes on top, not enablement.

Verification: all 35 patches, plus the tree patches, apply on vanilla linux-6.18.68 after the upstream generic
backport, pending, hack and airoha patches with GNU-strict `patch -F0` (no fuzz), in OpenWrt's order. An earlier check
with macOS BSD patch missed context drift that GNU patch rejects in CI (608, 744, 939, 990-01, now rebased).
The kernel compile is pending CI (Task 8).

Sync: `scripts/sync-naoki66.sh` vendors only the 20 verbatim naoki66 files (explicit allowlist). The PR patches
and the rebased patches are committed directly and are never overwritten by the sync.

## Carried patches (35)

Source: N = naoki66 verbatim; N-rb = naoki66, rebased onto the pin; PR = YYH2913 open upstream PR, carried under its PR file name.

| Patch | Purpose | Source | Rebased | Upstream PR |
|---|---|---|---|---|
| 130-mtd-spinand-esmt-... | disambiguate ESMT F50L2G41XA from Micron | N | n | |
| 200-watchdog-airoha-default-28s | 28 s hardware maximum watchdog default | N | n | |
| 204-pinctrl-airoha-mux-requested-AN7581-pins-as-GPIO | force-GPIO mux for requested pins; hooked into upstream gpio_request_enable | N-rb | y | |
| 310-11-net-airoha-disconnect-PHY-after-QDMA-teardown | PHY disconnect ordering | N | n | |
| 608-net-pcs-airoha-add-AN7581-PON-line-modes | PCS line modes and variant lifecycle (base for later PCS patches) | N-rb | y (context, field) | |
| 620-net-pcs-airoha-drop-shared-interface-for-an-restart | an_restart without shared interface state | PR | y (608 context) | #27409 |
| 621-net-pcs-airoha-AN7581-avoid-resetting-TXPCS-on-link-up | keep TXPCS across link up | N | n | #27413 (same code) |
| 621-net-pcs-airoha-fix-2L-TXPLL-TCL-regmap-fields | 2-lane TXPLL TCL enable fields | PR | n | #27409 |
| 622-net-pcs-airoha-fix-forced-10M-SGMII-link-mode-constant | forced 10M SGMII constant | PR | n | #27410 |
| 623-net-pcs-airoha-fix-AN_FORCE_CL37-register-bank | AN_FORCE_CL37 bank, clear on mode change | PR | n | #27410 |
| 624-net-pcs-airoha-fix-TXPLL-regmap-fields | TXPLL SSC delta field order (complementary to PR 621) | N | n | |
| 624-net-pcs-airoha-use-SDK-crossing-search-for-RX-calibration | SDK crossing search for RX calibration (replaces naoki 628) | PR | n | #27411 |
| 625-net-pcs-airoha-fix-USXGMII-rate-adaptation-on-speed | USXGMII rate adaptation on speed change (replaces naoki 620) | PR | n | #27412 |
| 626-net-pcs-airoha-gate-in-band-USXGMII-on-completed-AN | gate in-band USXGMII on completed AN | PR | n | #27412 |
| 627-net-pcs-airoha-relink-completed-live-USXGMII-speed-changes | relink on live USXGMII speed change | PR | n | #27412 |
| 630-net-pcs-airoha-add-rxlock-recovery-backoff | back off SigDet/CDR recovery; no PR covers it | N-rb | y (context) | |
| 743-net-phy-realtek-restore-optional-RTK-SerDes-patch | optional RTK SerDes patch | N | n | |
| 744-net-phy-realtek-reapply-RTK-SerDes-after-aneg | retry RTK SerDes until carrier | N-rb | y (context) | |
| 745-net-pcs-airoha-extend-manual-rx-calib-to-E2-silicon | E2 RX calibration and recovery | N | n | |
| 747-02-net-phy-realtek-report-actual-RTL826x-autonegotiated-speed | RTL826x actual speed | N | n | |
| 747-net-phy-realtek-add-RTL8261-USXGMII-inband-control | RTL8261 USXGMII in-band | N | n | |
| 926-net-airoha-npu-bound-mailbox-wait | bound NPU mailbox wait | N | n | |
| 927-net-airoha-select-NBQ-for-PPE-egress-on-external-SerDes | NBQ select for external SerDes | N | n | |
| 928-01-net-airoha-npu-attach-coherent-pool | NPU coherent pool | N | n | |
| 928-02-dt-bindings-net-airoha-npu-dma-pool | NPU DMA pool binding | N | n | |
| 929-03-phy-airoha-match-vendor-IDAC-coarse-search-and-log-lock | PHY IDAC coarse search | N | n | |
| 929-net-airoha-refill-RX-rings-with-no-host-descriptors | RX ring refill | N | n | |
| 939-net-airoha-npu-validate-wlan-tx-bufid-reservation | MT7996 tx-bufid size check | N-rb | y (context) | |
| 950-PCI-mediatek-gen3-configure-EN7581-link-... | EN7581 PCIe link and dual-HIF PERST order | N | n | |
| 951-phy-airoha-preserve-pcie-mode-during-usb3-calibration | keep PCIe mode in USB3 calibration | N | n | |
| 980-revert-fraglist-gro-by-default | revert fraglist GRO default | N | n | |
| 990-01-smartrg-netfilter-nf_flow_table-invalidate-... | invalidate flows on FDB roaming | N-rb | y (context) | |
| 9999-40-net-airoha-export-existing-hardware-ethtool-stats | GDM counters in ethtool -S | N | n | |
| 9999-42-net-macvlan-add-ndo-fill-forward-path | macvlan ndo_fill_forward_path | N | n | |
| 9999-44-net-airoha-npu-serialize-mailbox-completion | serialize NPU mailbox completion | N-rb | y (see below) | |

Tree patch: `tree-patches/airoha-pcs-reg-size-pr27410.patch` (PCS reg size 0x60 to 0x64 in an7581.dtsi/an7583.dtsi),
the dtsi part of PR #27410, kept out of `overlay/` per R1.

Rebase notes. Each rebased patch keeps its original header and adds a `[rebased onto OpenWrt 3bff380]` line.
- 204: upstream already has `airoha_pinmux_gpio_request_enable()`; the force-GPIO call is merged into it and the separate wrapper removed.
- 630: context rebase; `AIROHA_PCS_MAX_RX_SIGDET_PRESENCE_CNT` (defined by naoki 310-09, not upstream) replaced by literal 4.
- 620 (PR #27409): hunk context in `pcs-airoha.h` adjusted for naoki 608, so it depends on 608.
- 9999-44: the mailbox timeout/error counters and debugfs hooks are removed because they belong to dropped 9996/9999-15.
- 608, 744, 939, 990-01: context lines only, to match the pin's tree (GNU patch rejected 608 in CI).
- 608 also stores the PON RX interface in a new `priv->pon_interface`: naoki66's 310-09 has `interface` in `struct airoha_pcs_port`, upstream's keeps it in `airoha_pcs_priv` (which 620 then removes), so `port->interface` failed to compile in CI. The PON PCS has one port, and 627's context covers the whole port struct, so the field goes in priv beside `pon_mode`.

## Dropped

| naoki66 patch(es) | Reason |
|---|---|
| 265 | superseded: upstream 267-01 already uses `devm_reset_control_get_optional_exclusive` |
| 263-01, 263-02 | upstream already carries them (as 263-02/03) |
| 620 | replaced by PR #27412 (625/626/627), same fix restructured |
| 628 | replaced by PR #27411 (624-SDK), same code |
| 629 | USXGMII rate adaptation in get_state; needs a real re-port against the PR's restructured functions (more than a context rebase); functionality overlaps PR #27412 |
| 9999-45 | relink part overlaps PR 627; calibration retry limit already in PR #27411; uncovered piece is one line (`phydev->master_slave_state = MASTER_SLAVE_STATE_UNKNOWN;` in `rtl826x_read_status`), not carried |
| 920-17 | PPPoE header in PPE/WAN MTU; applies but does not compile, it uses `AIROHA_DEV_F_PON` defined only by dropped 922. A WAN-wide rebase would change its semantics |
| 990-02 | uses `struct netevent_bridge_path` / `NETEVENT_BRIDGE_PATH_CHANGE`, defined only by naoki66's generic `pending-6.18/9998-net-notify-bridge-path-changes.patch` (not carried); its only emitter is the dropped 9999-46 |
| 920-20, 922, 925 | PON series (dropped by owner decision) |
| 140, 141, 142 | EN7581 raw/parallel NAND (ECC, controller, disabled dts nodes); the XR1710G boots from SPI-NAND (`snfi`/`spi_nand`). 140 also left `MTD_NAND_ECC_MEDIATEK` unset, failing kernel configure |
| 205, 206 | split PON TX_DISABLE GPIO (AN7581, AN7583); no XR1710G dts node uses the PON TX_DISABLE pin function (its `pon_pcs` is only the 10G SerDes) |
| 403 | AN7583 eFuse driver; wrong SoC. It also left `NVMEM_AIROHA_EFUSE` unset, failing kernel configure |
| 9990, 9993, 9994, 9995, 9996, 9999-11, -12, -14, -15, -16, -17, -18, -41, -43, -46 | PPE-offload series (dropped by owner decision) |

Dependency check (symbols defined by dropped patches against kept patches): the only dependency found was 920-17 on
`AIROHA_DEV_F_PON` (dropped above), plus 9999-44 on 9996/9999-15 counters and debugfs (removed in the rebase).
naoki66 airoha patches whose names match upstream's but differ in content are not overridden.

Generic patches: naoki66's `target/linux/generic` (backport/pending/hack-6.18) has 26 patches absent from the pin
(e.g. 675-01..07 bridge flow offload, 9998 bridge path notifier, 952 conntrack events, 9918/9990 eip93). Method: the
symbols defined by each absent patch (added `#define`, struct/enum and function lines) were matched against the added
lines of every carried patch, then each carried patch was grepped for the key symbols. Result: the only hit was 990-02
(dropped above); no other carried patch uses a symbol from a patch we lack. This is a
heuristic scan; the CI kernel compile is the real check.

Same-named airoha patches whose naoki66 version differs from the pin's (310-09, 310-10, 203-01, 203-02, 605, 250-01):
we keep upstream's (newer) versions and do not override them. Carried patches written against naoki66's older 310-09
(608, 745, 630) are marked compile-check in CI; 630 was already context-rebased for the difference, and 608 for the `interface` field. A diff of the struct definitions in both 310-09 versions shows that field as the only difference.

## Upstream PR mapping

| PR | Content | Relation to naoki66 |
|---|---|---|
| #27409 | 620-drop-shared, 621-2L-TXPLL | differs from naoki 624 (complementary); both carried |
| #27410 | 622, 623, dtsi reg size (tree patch) | no naoki counterpart |
| #27411 | 624-SDK crossing search | same code as naoki 628; replaced |
| #27412 | 625, 626, 627 | overlaps naoki 620, partly 629 and 9999-45; replaced |
| #27413 | AN7581 TXPCS reset on link up | same code as naoki 621; naoki 621 kept |

The PRs are open and may change upstream; re-check them when bumping the pin.

## Other open upstream PRs carried as tree patches

Not kernel patches. Each is the unchanged output of `gh pr diff <n> -R openwrt/openwrt`, git-applied at the tree root
by `build.sh prepare` in sorted order (`tree-patches/`, R1). State checked OPEN when added. Drop each file when its PR
is merged upstream and the pin moves past it.

| PR | Title | File | Why carried |
|---|---|---|---|
| #27037 | airoha: an7581: disable RTD2 on Gemtek boards | `tree-patches/pr27037-disable-rtd2-gemtek.patch` | Gemtek dtsi: disables the unused RTD2 hwmon channel |
| #27056 | airoha: an7581: handle relocated Gemtek factory data | `tree-patches/pr27056-gemtek-factory-data-reloc.patch` | platform.sh finds the DSD/EEPROM after NAND bad-block relocation and rebuilds the factory volume |
| #27305 | hostapd: skip radar DFS requirement check on 6 GHz band | `tree-patches/pr27305-hostapd-6ghz-dfs-check.patch` | 6 GHz AP start (Makefile bump plus 968 package patch) |
| #27405 | airoha: fix AN7581 NPU WLAN tx-bufid reserved-memory overlap | `tree-patches/pr27405-npu-wlan-txbufid-reserved-mem.patch` | fixes the reserved-memory overlap in an7581-npu-wlan.dtsi; pairs with carried 939 |

Not carried: #26929 (airoha_fan hwmon path) — left out by the owner 2026-12-17; our first boot disables airoha_fan when the fancontrol service is installed.

`tree-patches/airoha-pcs-reg-size-pr27410.patch` (PR #27410 dtsi part) follows the same rule.

#27056 on our layout: it does not conflict with `xr1710g-supported-devices.patch` (that one only edits
`image/an7581.mk`; `build.sh prepare` applied everything cleanly). On sysupgrade for `gemtek,xr1710g-ubi`,
`platform_check_image` runs `fit_check_image`, then `platform_do_upgrade` runs `gemtek_prepare_factory` before
`fit_do_upgrade`. `gemtek_prepare_factory` returns at once when the UBI `factory` volume holds a valid image (magic 9079
and plausible WAN/LAN MACs). Otherwise, if the `vendor` MTD partition (defined in the shared Gemtek dtsi, so present on
our device) has exactly one DSD block and one EEPROM at the expected spacing and the serial starts with XR1710G, it
builds a 64 KiB image (EEPROM, WAN MAC at 0x5000, LAN MAC at 0x6000, fan id at 0x7000, serial at 0x8000) and writes it to
the `factory` static volume (in-place update, or ubirmvol/ubimkvol, shrinking rootfs_data by one LEB if no space is
free), then verifies by byte compare, truncating the volume on mismatch. Every failure path logs and returns without
aborting the upgrade. It reads `vendor` only; it never writes it.

## M1 hand-off checklist (owner, no flashing yet)

1. CI (Task 8) builds the image for the XR1710G.
2. Confirm all 35 kernel patches compile (R2: not verified locally).
3. Review the dropped table above, especially 629/9999-45 and 920-17, before relying on 10G or PPPoE offload.
