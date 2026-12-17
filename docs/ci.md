# CI notes

- `build.yml` builds on pull requests to main, push to main, `v*` tags and manual dispatch. The build job only has `contents: read`, so PR builds get no write token; a PR's dl cache is scoped to its own ref. Tags also create a release (separate write-token job, no build code). The artifact includes `*.buildinfo` (what the build used).
- Everything is pinned in `upstream.lock`, including the OpenWrt feeds (`FEED_<NAME>_SHA`); `build.sh prepare` writes `feeds.conf` with `^sha` and fails on a feed with no pin. The bump workflow moves the feed pins with OPENWRT_SHA (heads of the feeds listed in `feeds.conf.default` at the new SHA, via `scripts/feed-heads.sh`).
- A failed `build` stage reruns at `-j1 V=s`, so a failing kernel/mt76 patch (`Hunk #N FAILED`, `Patch failed!  Please fix <file>!`) lands in the log; the bump PR body greps for those.
- `bump.yml` (Mondays 03:00 UTC) builds a new upstream OpenWrt SHA in a token-less job and opens or updates PR `bot/bump-openwrt` from a second job. The repo setting "Allow GitHub Actions to create and approve pull requests" must be on.
- PRs created with `GITHUB_TOKEN` do not trigger workflows, so the `pull_request` trigger in `build.yml` does not fire for the bump PR: it has no CI check and its body is the build report. Re-run `build.yml` manually on the branch if wanted.
- No dl cache in bump.yml (it builds untrusted code in the default-branch cache scope); build.yml skips the cache on tags.
