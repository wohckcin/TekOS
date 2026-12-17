# XR1710G OpenWrt firmware with netui: design

Date: 2026-12-17. Status: approved and implemented; updated 2026-12-17 with
changes made during the build (repo layout, netui feed, CI, kernel patch set).
No image has built yet.

## Intent

A custom firmware image for the Brightspeed / Gemtek XR1710G (Airoha AN7581,
MT7996 Wi-Fi 7, 2 GiB RAM, 512 MiB SPI-NAND) that is **upstream OpenWrt**, not
ImmortalWrt, carries only what netui uses, and opens netui
(https://github.com/msjonker/netui) as the default admin console.

The existing community firmware for this router,
https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed, works but is
ImmortalWrt with many extra packages and features. The owner wants a lean OpenWrt
build with netui's full feature set available offline, plus Tailscale.

## Goals

- Boots the same way naoki66's current XR1710G firmware does: stock vendor
  bootloader in the first 6 MiB, chainloader at NAND `0x600000` (1 MiB), UBI
  at `0x700000`, size `0x1b700000` (439 MiB). Kernel and rootfs inside UBI
  (`fit` volume).
- Based on upstream OpenWrt `main`, pinned to one commit.
- Wi-Fi uses **naoki66's mt76 package** (its Makefile and patches), not
  upstream's: it carries the AN7581 NPU offload option, the XR1710G
  `npu_single_hif=0` module parameter and ~20 MT7996 fixes.
- netui and every netui add-on built into the image (list below), plus
  Tailscale and `kmod-ifb`, so every netui feature works without downloading
  packages. Kernel-module add-ons cannot be installed later from the online
  feeds, because those modules are built for upstream's kernel, not this one.
- Browsing to the router opens netui.
- Fan control in LuCI (owner request, added after approval): naoki66's
  `luci-app-airoha-fancontrol` from `naoki66/luci-app-airoha`, pinned. Shows
  temperature and fan RPM; modes auto (quiet / balanced / performance /
  custom curve) or manual PWM. Its default "balanced" curve equals the vendor
  curve upstream's `airoha_fan` already sets, so out-of-the-box behaviour is
  unchanged. netui has no fan page; this one lives in LuCI.

## Non-goals

- Anything from naoki66's tree that netui does not use: honk, Lucky,
  `luci-app-naoki66-overview`, PassWall,
  Chinese-ISP IPv6 tweaks.
- OpenClash (raised and dropped by the owner).
- The XG2010G, Nokia XG-040G and other AN7581 boards.
- The full-NAND layout (naoki66's `gemtek_xr1710g-ubi`, compat 2.0, missing
  trueKey).
- netui's online firmware update (`owut` / attended sysupgrade). It is left
  out of the image on purpose (see Package set). netui's "Install It by Hand"
  with this project's sysupgrade file is the upgrade path. This is accepted.
- Signing images or running a package repository.

## Anti-goals (a failure even if it builds)

- An image that can brick a router already on naoki66's firmware, or that a
  naoki66 image can be flashed over by accident.
- Silently running upstream's mt76 instead of naoki66's.
- A diff against upstream that cannot be read in one sitting.

## Key facts found during design

- Upstream OpenWrt `main` already has `target/linux/airoha`, subtarget
  `an7581`, kernel 6.18, and a device `gemtek_xr1710g-ubi`
  (`an7581-gemtek_xr1710g-ubi.dts`) whose partitions are **the same chainloader
  layout** (vendor 0–6 MiB, chainloader `0x600000`, ubi `0x700000` size
  `0x1b700000`, reserved_bmt `0x1be00000`). It also builds the
  `chainload-uboot.itb` artifact.
- **Name clash.** naoki66 calls the chainloader layout `gemtek_xr1710g`
  (board `gemtek,xr1710g`) and uses `gemtek,xr1710g-ubi` for the unfinished
  full-NAND layout. Upstream uses `gemtek,xr1710g-ubi` for the chainloader
  layout. Hence the `SUPPORTED_DEVICES` rule below.
- naoki66 carries 60 kernel patches in `target/linux/airoha/patches-6.18` that
  upstream does not. Relevant to the XR1710G: Airoha PCS (USXGMII, RX
  calibration, TXPLL), Realtek RTL826x 10G PHY, PCIe Gen3 dual-HIF, NPU
  (mailbox wait, coherent pool, wlan buffer ids, RX refill), PPE/QDMA fixes,
  watchdog. Not relevant: PON/xPON, EN7581 parallel NAND, AN7583, USB PHY.
- naoki66's board package `airoha-an7581-mt7996-board` sets Wi-Fi defaults
  (regdomain etc.); `airoha-en7581-mt7996-npu-firmware`, `rtl826x-firmware`,
  `kmod-hwmon-nct7802` are needed by the device.
- netui 0.7.0 has an OpenWrt package Makefile in `openwrt/` (pure web files +
  ucode, no compiled code). Its `DEPENDS`: rpcd, rpcd-mod-iwinfo,
  rpcd-mod-file, rpcd-mod-ucode, ucode-mod-digest, ucode-mod-rtnl,
  uclient-fetch, uhttpd, uhttpd-mod-ubus, luci-base. Login is an rpcd `login`
  section `rpcd.netui` made by `netui-passwd`, which reads the password twice
  from stdin and needs at least 8 characters.

## Approaches considered

1. **Thin build repo (chosen).** The repo holds only what is ours: the pinned
   upstream commit, overlays, a netui feed, a seed config and first-boot files.
   A script (and CI) clones OpenWrt at the pin, applies the overlays and
   builds. Upstream bumps are a one-line pin change; the cost is that a patch
   may stop applying on a bump and needs a refresh.
2. **Full fork of openwrt/openwrt** (naoki66's model). Free to change
   anything, but our changes get buried in a huge tree and upstream merges
   grow conflicts.
3. **ImageBuilder on upstream's published images.** Rejected: cannot replace
   the mt76 kernel modules with naoki66's.

The owner picked 1.

## Design

### Repo layout (in this folder, `tekos`)

As built (updated 2026-12-17; the first draft had a netui wrapper Makefile,
`feeds.conf.extra`, and tree patches inside `overlay/`):

```
upstream.lock            # OpenWrt URL + SHA, OpenWrt feed SHAs, naoki66 SHA, netui tag, fan-control app SHA
build.sh                 # clone/checkout, copy overlay, git-apply tree-patches, feeds, config, make
seed.config              # diffconfig: target, device, package set
mise.toml                # tool versions: node 24 (netui build, local and CI), shellcheck, zizmor, actionlint
overlay/
  package/kernel/mt76/                    # naoki66's mt76, verbatim
  target/linux/airoha/patches-6.18/       # kernel patches for XR1710G hardware (docs/kernel-patches.md)
tree-patches/            # git-applied at the tree root: SUPPORTED_DEVICES, NPU Kconfig, mt76 name, open upstream PRs
files/                   # rootfs overlay: uci-defaults for first boot
scripts/, tests/         # config/image checks, naoki66 sync, bump helpers; one test per task
.github/workflows/build.yml
.github/workflows/bump.yml  # weekly upstream-bump pull request
README.md                # flashing, upgrading from naoki66, defaults, warnings
```

netui is fed from its own `openwrt/` Makefile at the pinned tag (a symlinked
feed, no wrapper), because OpenWrt's `scan.mk` only indexes a Makefile whose
own text calls `BuildPackage`.

### Target and device

- `CONFIG_TARGET_airoha=y`, `CONFIG_TARGET_airoha_an7581=y`, device
  `gemtek_xr1710g-ubi` (upstream's chainloader-layout profile), single profile.
- In the image definition, add `gemtek,xr1710g` to `SUPPORTED_DEVICES` so a
  router running naoki66's firmware (board name `gemtek,xr1710g`) accepts the
  sysupgrade. Do **not** add a compat-version 2.0; the layout is the same, so
  settings can be kept.
- Device packages as naoki66's `gemtek_xr1710g-common`, minus naoki66-only
  items, with `wpad-mesh-mbedtls` instead of upstream's `wpad-basic-mbedtls`
  (netui mesh and client steering).

### Package set

netui and its dependencies, plus every netui add-on:

| Feature | Package |
|---|---|
| Smart Queues | `sqm-scripts`, `kmod-ifb` (explicit, as the owner asked) |
| UPnP / NAT-PMP | `luci-app-upnp` |
| Dynamic DNS | `luci-app-ddns` |
| Multi-WAN | `mwan3` |
| Speed test | `speedtestcpp` (smaller than `librespeed-cli`) |
| WireGuard server / VPN client | `luci-proto-wireguard` |
| VPN site rules | `dnsmasq-full` (replaces `dnsmasq`) |
| Tailscale | `tailscale` |
| Cloudflare Tunnel | `cloudflared` |
| DNS over HTTPS | `https-dns-proxy` |
| Wake-on-LAN | `etherwake` |
| Wi-Fi schedules | `wifischedule` |
| Ad blocking | `adblock-fast` |
| Guest portal | `opennds` |
| Usage history | `nlbwmon` |
| Fan control (LuCI, not netui) | `luci-app-airoha-fancontrol` (+`luci-compat`) |
| Firmware updates | **not included**: `owut` and `luci-app-attendedsysupgrade` are removed (see below) |

**Why no `owut` (designer's call, checked 2026-12-17):** OpenWrt snapshots
publish `gemtek_xr1710g-ubi` (profiles.json r39461, supported device
`gemtek,xr1710g-ubi`), so the build server *can* build an image for this
board. An online update from netui would silently install plain upstream:
upstream mt76, none of the carried kernel patches, no add-ons. The owner's
add-on list did not include firmware updates and they accepted that online
update would not apply. netui's "Install It by Hand" with this project's
sysupgrade file stays the upgrade path.

Also: `luci` (minimal, still reachable for what netui does not cover), HTTPS
for uhttpd (`luci-ssl` or `px5g-mbedtls` as upstream does). Nothing else is
added on top of upstream defaults.

Every add-on is installed switched off, as netui itself would install it
(guest portal and DNS over HTTPS disabled; the others idle until configured).

### First boot

A `files/etc/uci-defaults/` script, run once:

1. If `rpcd.netui` does not exist, create it with password `12345678` by
   piping the password twice into `netui-passwd` (owner's choice B: a
   default netui password on every router). Existing logins are kept, so
   upgrades never reset a changed password.
2. Make `/` on uhttpd open netui (`/netui/`); LuCI stays at `/cgi-bin/luci`.
3. Wi-Fi stays off (OpenWrt default), so the public default password is only
   usable over a cable. netui's Set Up turns Wi-Fi on and sets the root
   password.
4. If `/etc/init.d/fan` exists, disable `airoha_fan`. The fan package's own
   postinst does this only on a live install, not in an image build; left
   enabled, both run at `START=99` and the later one overwrites the curve the
   owner chose.

Root keeps OpenWrt's default (no password) until Set Up. LAN `192.168.1.1`.

### Build

- `build.sh`: read `upstream.lock`, clone/checkout OpenWrt, copy `overlay/`
  over the tree, apply `*.patch` overlays with `git apply`, add the netui feed,
  `./scripts/feeds update -a && install -a`, `cp seed.config .config`,
  `make defconfig`, then check the result (below) and `make`.
- GitHub Actions workflow running the same script on push, pull request and
  tag (Node 24 via mise; actions pinned by commit SHA; hardened per zizmor); uploads
  `sysupgrade.itb`, `chainload-uboot.itb`, `sha256sums`, the package
  manifest. Local builds use the same script (Linux x86_64; on this Mac, in a
  Linux container or VM).
- After `make defconfig`, the build **fails** if any of these is missing from
  `.config`: `kmod-mt7996e` from our mt76 (`CONFIG_PACKAGE_MT7996_NPU=y`
  exists only in naoki66's copy, so it doubles as the check), `kmod-ifb`,
  `tailscale`, `netui`, every add-on in the table. `make defconfig` drops
  unavailable packages silently, so this check is what keeps the list honest.

### Keeping up with upstream

- Manual bump: change the OpenWrt SHA in `upstream.lock`, run `build.sh`. A
  patch that no longer applies or a package dropped by `make defconfig` stops
  the build. The naoki66 pin (mt76 + kernel patches) is bumped the same way,
  and those two always move together.
- **Weekly update pull request (owner's choice):** a scheduled GitHub Actions
  workflow (`.github/workflows/bump.yml`) sets the OpenWrt pin to the latest
  `main`, runs the full build, and opens or updates one pull request with the
  result: pass, or which patch or package failed. It never merges or releases
  by itself; a test boot on a real router comes before merging.

### Flashing and upgrade (README)

- **The owner's router runs the http-uboot chainloader**
  (https://github.com/YYH2913/http-uboot), not naoki66's. Its layout names:
  `UBI 2.0` = ubi `0x700000` size `0x1b700000` (439 MiB, 528-PEB reserved
  tail), `UBI 1.5` = `0x1d9c0000`, `UBI 1.0` = `0x1f700000`. Upstream's DTS
  and this image use `0x1b700000`, i.e. **UBI 2.0**, the http-uboot default.
  The UBI volumes it boots (`ubootenv`, `ubootenv2`, `fit`, `rootfs_data`)
  are what upstream's `KERNEL_IN_UBI` / `UBOOTENV_IN_UBI` image produces.
  This project never writes the chainloader; the image's `ubi` reg must stay
  `0x1b700000`, and the build checks it (extract the FIT's FDT, as the
  http-uboot README shows).
- **First flash (and recovery):** http-uboot's HTTP recovery page
  (`http://192.168.255.1`, PC on the 10GbE port, hold reset at power-on):
  target `firmware`, layout `UBI 2.0`, upload `sysupgrade.itb`. A layout
  mismatch shows as `Waiting for root device /dev/fit0`. Because the
  chainloader is never touched, a bad image is always recoverable here.
- From naoki66's ImmortalWrt (same layout): sysupgrade with this image; the
  `SUPPORTED_DEVICES` entry makes it accepted. Prefer not keeping settings
  the first time, since ImmortalWrt config may name packages that are not
  here.
- From stock firmware: install a chainloader first (http-uboot or naoki66's,
  per their READMEs), then flash this image.
- Warnings: never flash naoki66's `gemtek_xr1710g-ubi` (full-NAND) image on a
  router running this firmware; back up NAND before the first flash.
- **Guard against naoki66's full-NAND image (designer's call):** that image
  carries the same board name as ours but compat version 2.0; ours stays at
  the default 1.0. OpenWrt's sysupgrade refuses an image whose compat major
  version differs from the device's unless forced, so it is blocked without
  renaming the board. The builder confirms this refusal on the test router
  (`sysupgrade -T` with naoki66's `-ubi` image).
- **Going back to naoki66's firmware (designer's call):** naoki66's image
  lists only `gemtek,xr1710g`, so normal sysupgrade refuses it on this
  firmware. Rollback is through the chainloader's HTTP recovery page (upload
  the `sysupgrade.itb`) or `sysupgrade -F -n`; the README documents both.

## Left to the builder

- **Which naoki66 kernel patches to carry.** First decided as 58 of the 60;
  revised 2026-12-17 by the owner ("rebase core") after only 32 applied on the
  pin, because naoki66's tree sits on kernel 6.18.66 with modified upstream
  patches. Now carried: the naoki66 patches that apply unchanged, YYH2913's
  open PCS PRs #27409–#27412 in place of naoki66's 620/628/629/9999-45,
  hand-rebased 204, 630 and 9999-44, and open PRs #27037, #27056,
  #27305, #27405 as tree patches. Dropped: PON and PPE-offload series (NAT
  offload runs on the CPU), 265 (upstream has it), 920-17 and 990-02 (need
  dropped patches). Revised again the same day: upstream already supports the
  board, so naoki66's patches are fixes, not enablement, and the owner dropped
  those for hardware the XR1710G lacks (140–142 raw NAND, 205/206 PON
  TX_DISABLE pin, 403 AN7583 eFuse). 140 and 403 also left Kconfig symbols
  unset, which fails OpenWrt's kernel configure. 608, 744, 939 and 990-01 were
  context-rebased after CI's GNU `patch` rejected 608. 35 patches are carried.
  Patch checks use GNU-strict `patch -F0`; macOS BSD `patch` hid that drift.
  The list and reasons are in `docs/kernel-patches.md`.
  Confirm the router boots with 10G ports, PCIe (Wi-Fi) and
  NPU up. Record the naoki66 commit the patches came from in
  `upstream.lock`.
- **Upstream's `chainload-uboot.itb` artifact** is not used or shipped as an
  install path; the README points to http-uboot. Whether to drop the artifact
  from releases is the builder's call.
- **Whether `airoha-an7581-mt7996-board` is needed** or upstream's board
  files already cover Wi-Fi defaults and MAC addresses.
- **Package availability**: checked 2026-12-17 against the OpenWrt snapshot
  indexes for `aarch64_cortex-a53` (base, luci, packages, routing) and the
  `airoha/an7581` kmods (kernel 6.18.41). Every add-on, every netui
  dependency, `kmod-ifb`, `kmod-sched-cake`, `kmod-wireguard`, `kmod-tun`,
  `wpad-mesh-mbedtls` and the device firmware packages are present. Upstream's
  `kmod-mt7996e` there is mt76 `2026.07.01~59676919`, five months older than
  naoki66's `2026-12-09 d51a5f8`. The defconfig check still guards the pinned
  commit.
- **netui feed** (decided): netui is cloned at the pinned tag, its web UI
  (`dist/`) built with Node 24, and its own `openwrt/Makefile` fed through a
  symlinked feed (see Repo layout).
- **uhttpd redirect** mechanism (index redirect page vs uhttpd `home`).

## Risks

- Flashing this router can brick it if the chainloader slot is damaged; this
  project never writes it. A full NAND backup (http-uboot's backup page)
  comes before the first flash.
- **Testing loop (designer's call):** the owner has one XR1710G with
  http-uboot. The builder builds; the owner flashes through the recovery page
  and reports back per milestone (boots, 10G ports, Wi-Fi on all three bands,
  NPU offload, netui login, add-ons). Without a serial console, a boot that
  hangs gives no log, so the first milestone is the smallest bootable image
  (upstream config + our mt76 only) before adding patches and packages.
- naoki66's mt76 patches target naoki66's kernel patches; carrying the mt76
  package without its matching NPU kernel patches may not build or may crash.
  The two must move together.
- `main` moves daily; the pin plus the defconfig check keep builds
  reproducible, but every bump needs a test boot.
