# Patches on top of the base (XR1710G, kernel 6.18)

Base: [YYH2913/openwrt `xr1710g-6.18-integration`](https://github.com/YYH2913/openwrt/tree/xr1710g-6.18-integration),
pinned in `upstream.lock` (`OPENWRT_SHA`). The branch is upstream OpenWrt plus Yanghan Ye's XR1710G work: the airoha
PCS/10G fixes (his upstream PRs #27409 to #27412 are integrated), Realtek PHY, NPU/PPE offload, an mt76 patch stack with
the NPU path on by default, mac80211 fixes, and the fan, NPU and Wi-Fi defaults for the board.

This repo carries **no kernel or mt76 patches** (`overlay/` is empty). The naoki66 patch set and its luci-app-airoha
feed were removed on 2026-12-18: the branch covers the same hardware and both stacks touch the same files.

## Tree patches (`tree-patches/`, applied with `git apply` in name order)

| Patch | What | Why still here |
|---|---|---|
| `pr27037-disable-rtd2-gemtek.patch` | Disables the nct7802's unwired RTD2 temperature channel on Gemtek boards (dts) | openwrt PR #27037, open; not in the branch |

Dropped with the switch: `airoha-npu-kconfig` (the branch builds `NET_AIROHA_NPU=y` and enables the mt76 NPU
path unconditionally), `mt76-device-name` (targeted naoki66's mt76 Makefile), `airoha-pcs-reg-size-pr27410` (in the
branch), `pr27056-gemtek-factory-data-reloc` (the branch has its own `gemtek_prepare_factory`),
`pr27405-npu-wlan-txbufid-reserved-mem` (in the branch), `pr27305-hostapd-6ghz-dfs-check` (the branch dropped
its own copy as redundant in b33013d430; owner removed it 2026-12-18), `xr1710g-supported-devices` (added
`gemtek,xr1710g` for naoki66-layout routers; compat 2.0 forces `sysupgrade -F` from those anyway, and the wpad swap is
in `seed.config`; owner removed it 2026-12-18).

## Checking a new pin

Moving the pin is by hand: set `OPENWRT_SHA` (and the `FEED_<NAME>_SHA` lines if the feeds need to move) in
`upstream.lock`. `build.sh prepare` fails if a tree patch no longer applies. Kernel and mt76 patch failures show up in
the CI build log (`Hunk #N FAILED`, `Patch failed!`). `scripts/check-image.sh` checks compat version 2.0,
the supported devices, the package manifest and that no first-boot script sets LuCI's language.
