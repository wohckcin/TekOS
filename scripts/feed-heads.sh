#!/usr/bin/env bash
# Usage: feed-heads.sh < feeds.conf.default
# Prints FEED_<NAME>_SHA=<sha> for each src-git feed: head of its `;branch`, else of its default branch.
set -euo pipefail
while read -r kind name src _; do
  [ "$kind" = src-git ] || continue
  ref=HEAD; case "$src" in *\;*) ref=refs/heads/${src#*;};; esac
  sha=$(git ls-remote "${src%%;*}" "$ref" | head -n1 | cut -f1)
  case "$sha" in *[!0-9a-f]*|"") echo "bad ls-remote result for $name: '$sha'" >&2; exit 1;; esac
  [ "${#sha}" = 40 ] || { echo "bad ls-remote result for $name: '$sha'" >&2; exit 1; }
  echo "FEED_$(echo "$name" | tr a-z A-Z)_SHA=$sha"
done
