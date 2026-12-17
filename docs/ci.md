# CI notes

- `build.yml` builds on push to main, `v*` tags and manual dispatch; tags also create a release (separate write-token job, no build code).
- `bump.yml` (Mondays 03:00 UTC) builds a new upstream OpenWrt SHA in a token-less job and opens or updates PR `bot/bump-openwrt` from a second job. The repo setting "Allow GitHub Actions to create and approve pull requests" must be on.
- PRs created with `GITHUB_TOKEN` do not trigger workflows, and `build.yml` has no `pull_request` trigger, so that PR has no CI check: its body is the build report. Re-run `build.yml` manually on the branch if wanted.
- No dl cache in bump.yml (it builds untrusted code in the default-branch cache scope); build.yml skips the cache on tags.
