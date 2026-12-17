# tekos

Upstream [OpenWrt](https://github.com/openwrt/openwrt) for the Gemtek/Brightspeed XR1710G, with [netui](https://github.com/msjonker/netui) as the admin console. This repo is a thin build: pins in `upstream.lock`, a seed config, a few tree patches, and first-boot scripts. Kernel patches and the open upstream PRs we carry are listed in [docs/kernel-patches.md](docs/kernel-patches.md).

The image includes Tailscale, cake/SQM (`kmod-ifb`, `kmod-sched-cake`, `sqm-scripts`) and the other add-ons in `seed.config`. They are installed but switched off until you turn them on in netui (Settings, System, Add-ons). Fan control is [luci-app-airoha-fancontrol](https://github.com/naoki66/luci-app-airoha): `/etc/init.d/fan` replaces `airoha_fan`, and a first-boot script disables `airoha_fan` so the two do not fight.

## Defaults and security

- `http://192.168.1.1` redirects to netui. LuCI is still at `/cgi-bin/luci`.
- First boot creates the netui user `netui` with password `12345678`. **This password is shared and public.** Anyone on your LAN can sign in with it.
- Wi-Fi is off and the console is LAN-only until you run Set Up in netui. root has no password until Set Up.
- Change both at first sign-in: Set Up turns Wi-Fi on and sets the root password; then change the netui password.
- The default login is only created when none exists, so a sysupgrade that keeps settings keeps your password.

## Flashing

This image uses the http-uboot chainloader layout (`UBI 2.0`). The chainloader is never written by this project, so a bad image can always be recovered from its recovery page.

**First flash, or recovery:** with [YYH2913/http-uboot](https://github.com/YYH2913/http-uboot) installed, open its recovery page (`http://192.168.255.1`, PC on the 10GbE port, hold reset at power-on). Choose target `firmware`, layout `UBI 2.0`, upload the `sysupgrade.itb`. If you pick the wrong layout the router hangs at `Waiting for root device /dev/fit0`; flash again with `UBI 2.0`. Back up NAND first (http-uboot has a backup page).

**From stock firmware:** install a chainloader first ([http-uboot](https://github.com/YYH2913/http-uboot) or the one in [naoki66's repo](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)), following their READMEs, then flash as above.

**From naoki66's chainloader-layout firmware** (the one that names the board `gemtek_xr1710g`, same layout as ours): sysupgrade with our image and do not keep settings, since its config may name packages that are not here.

**Never flash naoki66's full-NAND `gemtek_xr1710g-ubi` image on this firmware.** It has the same board name but compat version 2.0, and ours is 1.0, so sysupgrade refuses it. The same applies if you are on that full-NAND firmware and want to move to ours: sysupgrade refuses our image, so use the http-uboot recovery page instead.

**Going back to naoki66's chainloader-layout firmware:** use the recovery page (upload its `sysupgrade.itb`), or `sysupgrade -F -n <image>` on the router.

## Upgrading

Only through netui: Settings, System, "Install It by Hand", and pick this project's `sysupgrade.itb`. There is no online update: `owut` and attended-sysupgrade are left out because they would install plain upstream without our kernel patches or add-ons.

## Building

Linux only. Pins live in `upstream.lock`; environment variables of the same name override them.

```sh
./build.sh prepare <WORK>   # clone upstream, apply overlay, patches, files, feeds
./build.sh config <WORK>    # seed.config + defconfig + package checks
./build.sh build <WORK>     # make world; images are copied to <WORK>/out
./scripts/check-image.sh <WORK>/openwrt   # post-build checks on the real image
```

Tests: `tests/test-*.sh`.

## CI and the weekly bump

See [docs/ci.md](docs/ci.md). A Monday workflow builds a newer upstream OpenWrt and opens a bump PR. The repo setting "Allow GitHub Actions to create and approve pull requests" must be on. That PR has no CI check; its body is the build report. Every merge needs a test boot on the router before you trust it.
