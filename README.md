# tekos

Upstream [OpenWrt](https://github.com/openwrt/openwrt) for the Gemtek/Brightspeed XR1710G, with [netui](https://github.com/msjonker/netui) as the admin console. This repo is a thin build: pins in `upstream.lock`, a seed config, tree patches (`tree-patches/`) and an overlay, and first-boot scripts. Kernel patches and the open upstream PRs we carry are listed in [docs/kernel-patches.md](docs/kernel-patches.md).

The image includes Tailscale, cake/SQM (`kmod-ifb`, `kmod-sched-cake`, `sqm-scripts`) and the other add-ons in `seed.config`. They are packaged in the image. Tailscale's daemon runs from first boot but does nothing until you sign in; each feature is configured from netui. Settings, System, Add-ons lists what is installed (menu path from the netui v0.7.0 user guide). Fan control is [luci-app-airoha-fancontrol](https://github.com/naoki66/luci-app-airoha): `/etc/init.d/fan` replaces `airoha_fan`, and a first-boot script disables `airoha_fan` so the two do not fight.

## Defaults and security

- `http://192.168.1.1` redirects to netui. LuCI is still at `/cgi-bin/luci`.
- First boot creates the netui user `netui` with password `12345678`. **This password is shared and public.** Anyone on your LAN can sign in with it.
- Wi-Fi is off and the console is LAN-only (upstream OpenWrt's default firewall rejects input on WAN) until you run Set Up in netui. root has no password until Set Up.
- Set Up turns Wi-Fi on and sets the root password, but it does not touch the netui password: netui keeps its own sign-in (netui v0.7.0 user guide). So change the netui password **before** Set Up, while Wi-Fi is still off: over the cable, `ssh root@192.168.1.1` and run `netui-passwd` (run it again any time to change it). Then run Set Up.
- The default login is only created when none exists, so a sysupgrade that keeps settings keeps your password.

## Getting the image

Build it yourself (below), or download it from this repo: the `firmware` artifact of a build on `main`, or the assets of a `v*` release. Both hold `openwrt-airoha-an7581-gemtek_xr1710g-ubi-squashfs-sysupgrade.itb`, its `openwrt-airoha-an7581-gemtek_xr1710g-ubi.manifest` and `sha256sums`. Check it with `sha256sum -c --ignore-missing sha256sums` (the sums file lists more files than are published). The `*.buildinfo` files record what the build used.

naoki66's full-NAND image has a similar `gemtek_xr1710g-ubi` name. Ours is the one from this repo with a `sha256sums` next to it; do not use files from naoki66's releases here.

## Flashing

This image uses the http-uboot chainloader layout (`UBI 2.0`). The chainloader is never written by this project, so a bad image can always be recovered from its recovery page.

**First flash, or recovery:** with [YYH2913/http-uboot](https://github.com/YYH2913/http-uboot) installed, open its recovery page (`http://192.168.255.1`, PC on the 10GbE port, hold reset at power-on). Choose target `firmware`, layout `UBI 2.0`, upload the `sysupgrade.itb`. If you pick the wrong layout the router hangs at `Waiting for root device /dev/fit0`; flash again with `UBI 2.0`. The recovery page exists only once http-uboot is installed. Back up NAND first (http-uboot has a backup page).

**After flashing, check the factory volume** (carried upstream PR #27056 builds it from the vendor calibration data): `ubinfo -a` shows a `factory` volume, the WAN/LAN MACs match the label and Wi-Fi looks right. If a step of that first boot failed, the volume may be missing; the next sysupgrade rebuilds it.

**From stock firmware:** install a chainloader first ([http-uboot](https://github.com/YYH2913/http-uboot) or the one in [naoki66's repo](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)), following their READMEs, then flash as above.

**From naoki66's chainloader-layout firmware** (the one that names the board `gemtek_xr1710g`, same layout as ours): sysupgrade with our image and do not keep settings, since its config may name packages that are not here.

**Never flash naoki66's full-NAND `gemtek_xr1710g-ubi` image on this firmware.** It has the same board name but compat version 2.0, and ours is 1.0, so sysupgrade refuses it. The same applies if you are on that full-NAND firmware and want to move to ours: sysupgrade refuses our image, so you must go through a chainloader: if http-uboot is already installed, use its recovery page; if not, follow "From stock firmware" above to install a chainloader first.

**Going back to naoki66's chainloader-layout firmware:** use the recovery page (upload its `sysupgrade.itb`), or `sysupgrade -F -n <image>` on the router.

## Upgrading

Normally through netui (Settings, System, "Install It by Hand", pick this project's `sysupgrade.itb`); `sysupgrade` on the router also works. There is no online update: `owut` and attended-sysupgrade are left out because they would install plain upstream without our kernel patches or add-ons.

## Building

Linux x86_64 only (CI uses ubuntu-24.04), with the tools in `mise.toml` (`mise install`: Node 24 for netui, plus shellcheck, zizmor and actionlint for checks) and the packages `scripts/ci-setup.sh` installs. Pins live in `upstream.lock`; environment variables of the same name override them.

```sh
./build.sh prepare <WORK>   # clone upstream, apply overlay, patches, files, feeds
./build.sh config <WORK>    # seed.config + defconfig + package checks
./build.sh build <WORK>     # make world; images are copied to <WORK>/out
./scripts/check-image.sh <WORK>/openwrt   # post-build checks on the real image
```

Tests: `tests/test-*.sh`.

## CI and the weekly bump

See [docs/ci.md](docs/ci.md). A Monday workflow builds a newer upstream OpenWrt and opens a bump PR. The repo setting "Allow GitHub Actions to create and approve pull requests" must be on. That PR has no CI check; its body is the build report. Every merge needs a test boot on the router before you trust it.
