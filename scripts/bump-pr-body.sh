#!/usr/bin/env bash
# Usage: bump-pr-body.sh <status-dir> <short-sha>. Prints the bump PR body.
# status-dir holds <stage>.log files and, on failure, failed-stage.
set -euo pipefail
dir=${1:?usage: bump-pr-body.sh <status-dir> <short-sha>} sha=${2:?}
echo "Automated weekly bump of OPENWRT_SHA to \`$sha\`."
echo
if [ ! -f "$dir/failed-stage" ]; then
  echo "Build passed (prepare, config, build, image checks). Merge after review."
  exit 0
fi
stage=$(cat "$dir/failed-stage")
# Status files come from the untrusted build job: treat as data, allowlist the stage name.
case "$stage" in prepare|config|build|check-image) ;; *) echo "**Build failed** (unrecognised stage in status data)."; exit 0;; esac
log=$dir/$stage.log
echo "**Build failed at stage \`$stage\`.** Do not merge as is."
echo
patches=$( { grep -o 'patch failed: .*' "$log" || true; grep -E 'does not apply|Hunk #[0-9]+ FAILED' "$log" | head -n5 || true; } )
if [ -n "$patches" ]; then
  echo "A carried patch no longer applies:"
  echo '```'; echo "$patches"; echo '```'
  echo "Most likely an open upstream PR merged (#27037, #27056, #27305, #27405, #27409-#27413). Drop our copy as docs/kernel-patches.md says, then re-run."
  for n in $(echo "$patches" | grep -o 'pr[0-9]\{4,\}' | tr -d pr | sort -u); do echo "- carried patch matches upstream PR #$n"; done
  echo
fi
echo "Last 50 log lines:"
echo '```'; tail -n 50 "$log"; echo '```'
