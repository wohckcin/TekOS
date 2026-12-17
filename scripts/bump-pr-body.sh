#!/usr/bin/env bash
# Usage: bump-pr-body.sh <status-dir> <short-sha>. Prints the bump PR body.
# status-dir holds <stage>.log files and, on failure, failed-stage. Its content comes from the
# untrusted build job: it is only ever printed, never executed, with backticks stripped (so it
# cannot close our code fence), lines/length capped, and the whole body capped under GitHub's 65536.
set -euo pipefail
dir=${1:?usage: bump-pr-body.sh <status-dir> <short-sha>} sha=${2:?}
clean() { LC_ALL=C tr -d '`' | cut -c1-300; }

body() {
  echo "Automated weekly bump of OPENWRT_SHA to \`$sha\`."
  echo
  if [ ! -f "$dir/failed-stage" ]; then
    echo "Build passed (prepare, config, build, image checks). Merge after review."
    return
  fi
  local stage log patches n
  stage=$(head -c 40 "$dir/failed-stage")
  case "$stage" in prepare|config|build|check-image) ;; *) echo "**Build failed** (unrecognised stage in status data)."; return;; esac
  log=$dir/$stage.log
  [ -f "$log" ] || log=/dev/null
  echo "**Build failed at stage \`$stage\`.** Do not merge as is."
  echo
  patches=$( { grep -o 'patch failed: .*' "$log" | head -n 5 || true; grep -E 'does not apply|Hunk #[0-9]+ FAILED|Patch failed!' "$log" | head -n 5 || true; } | clean )
  if [ -n "$patches" ]; then
    echo "A carried patch no longer applies:"
    echo '```'; echo "$patches"; echo '```'
    echo "Most likely an open upstream PR merged (#27037, #27056, #27305, #27405, #27409-#27413). Drop our copy as docs/kernel-patches.md says, then re-run."
    for n in $(echo "$patches" | grep -o 'pr[0-9]\{4,\}' | tr -d pr | sort -u | head -n 10); do echo "- carried patch matches upstream PR #$n"; done
    echo
  fi
  echo "Last 50 log lines:"
  echo '```'; tail -n 50 "$log" | clean; echo '```'
}

body | head -c 60000
