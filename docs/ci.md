# CI notes

- `build.yml` builds on pull requests to main, push to main, `v*` tags and manual dispatch. The build job only has `contents: read`, so PR builds get no write token; a PR's dl cache is scoped to its own ref. Tags also create a release (separate write-token job, no build code). The artifact includes `*.buildinfo` (what the build used).
- Everything is pinned in `upstream.lock`, including the OpenWrt feeds (`FEED_<NAME>_SHA`); `build.sh prepare` writes `feeds.conf` with `^sha` and fails on a feed with no pin.
- Pins move by hand only (no scheduled bump): `OPENWRT_SHA` is a commit on `OPENWRT_BRANCH` at `OPENWRT_URL` (YYH2913's `xr1710g-6.18-integration`, which is rebased and force-pushed).
- A failed `build` stage reruns at `-j1 V=s`, so a failing kernel/mt76 patch (`Hunk #N FAILED`, `Patch failed!  Please fix <file>!`) lands in the log.
- build.yml skips the dl cache on tags.
