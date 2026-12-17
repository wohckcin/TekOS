#!/usr/bin/env bash
set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
KEYS="OPENWRT_URL OPENWRT_SHA NAOKI66_URL NAOKI66_SHA NETUI_URL NETUI_TAG AIROHA_APP_URL AIROHA_APP_SHA FEED_PACKAGES_SHA FEED_LUCI_SHA FEED_ROUTING_SHA FEED_TELEPHONY_SHA FEED_VIDEO_SHA"

# Lock file provides defaults; environment overrides win.
for k in $KEYS; do
  if [ -n "${!k+x}" ]; then eval "ovr_$k=\${$k}"; fi
done
. "$REPO/upstream.lock"
for k in $KEYS; do
  if [ -n "$(eval "echo \${ovr_$k+x}")" ]; then eval "$k=\$ovr_$k"; fi
done

prepare() {
  local work=$1
  local overlay=${OVERLAY_DIR:-$REPO/overlay}
  local tpatches=${TREE_PATCHES_DIR:-$REPO/tree-patches}
  local files=${FILES_DIR:-$REPO/files}
  local tree=$work/openwrt
  [ -d "$overlay" ] || { echo "overlay dir not found: $overlay" >&2; exit 1; }
  [ -d "$tpatches" ] || { echo "tree-patches dir not found: $tpatches" >&2; exit 1; }
  [ -d "$files" ] || { echo "files dir not found: $files" >&2; exit 1; }
  mkdir -p "$work"
  if [ -d "$tree/.git" ]; then
    git -C "$tree" reset --hard -q
    git -C "$tree" clean -fdxq -e dl -e feeds -e staging_dir -e build_dir
  elif [ -d "$tree" ]; then
    # Tree dir without .git (e.g. a restored dl/ cache): init in place, keep its contents.
    git -C "$tree" init -q
    git -C "$tree" remote add origin "$OPENWRT_URL"
  else
    git clone -q --filter=blob:none "$OPENWRT_URL" "$tree"
  fi
  git -C "$tree" cat-file -e "$OPENWRT_SHA^{commit}" 2>/dev/null || git -C "$tree" fetch -q origin "$OPENWRT_SHA"
  git -C "$tree" checkout -q --detach "$OPENWRT_SHA"
  rsync -a "$overlay"/ "$tree"/
  mkdir -p "$tree/files" && rsync -a "$files"/ "$tree/files"/
  local p
  while IFS= read -r p; do
    git -C "$tree" apply "$p" || { echo "patch failed: ${p#"$tpatches"/}" >&2; exit 1; }
  done < <(find "$tpatches" -name '*.patch' | LC_ALL=C sort)
  feeds "$work" "$tree"
}

# Builds netui's dist, wires the netui + airoha feeds, and installs feed packages
# so `config`'s make defconfig sees them.
feeds() {
  local work=$1 tree=$2 f
  if [ -d "$NETUI_SRC/.git" ]; then
    git -C "$NETUI_SRC" fetch -q --tags origin
    git -C "$NETUI_SRC" clean -fdxq
  else
    git clone -q "$NETUI_URL" "$NETUI_SRC"
  fi
  git -C "$NETUI_SRC" checkout -q -f "$NETUI_TAG"
  (cd "$NETUI_SRC" && eval "${NETUI_BUILD_CMD:-npm ci && npm run build}")
  # Upstream Makefile uses ./files and ./agent relative to the package dir.
  rm -rf "$work/netui-feed"
  mkdir -p "$work/netui-feed/netui"
  cp "$REPO/feeds/netui/netui/Makefile" "$work/netui-feed/netui/"
  ln -s "$NETUI_SRC/openwrt/files" "$work/netui-feed/netui/files"
  ln -s "$NETUI_SRC/openwrt/agent" "$work/netui-feed/netui/agent"
  { local line var sha
    while IFS= read -r line; do
      # shellcheck disable=SC2086 # word-split on purpose: kind name url
      set -- $line
      if [ "${1:-}" = src-git ]; then
        var=FEED_$(echo "$2" | tr a-z A-Z)_SHA; sha=${!var:-}
        [ -n "$sha" ] || { echo "no pin for feed $2: set $var in upstream.lock" >&2; exit 1; }
        echo "src-git $2 ${3%%;*}^$sha"
      else
        echo "$line"
      fi
    done < "$tree/feeds.conf.default"
    echo "src-link netui $work/netui-feed"
    echo "src-git airoha $AIROHA_APP_URL^$AIROHA_APP_SHA"
  } > "$tree/feeds.conf"
  (cd "$tree" && ./scripts/feeds update -a)
  # Install -a per default feed + netui; airoha gets one package only.
  for f in $(awk '/^src-/{print $2}' "$tree/feeds.conf.default") netui; do
    (cd "$tree" && ./scripts/feeds install -a -p "$f")
  done
  (cd "$tree" && ./scripts/feeds install -p airoha luci-app-airoha-fancontrol)
}

config() {
  local tree=$1/openwrt
  [ -d "$tree" ] || { echo "run prepare first: $tree not found" >&2; exit 1; }
  cp "$REPO/seed.config" "$tree/.config"
  (cd "$tree" && make defconfig && "$REPO/scripts/check-config.sh" .config)
}

build() {
  local work=$1
  local tree=$work/openwrt
  [ -d "$tree" ] || { echo "run prepare and config first: $tree not found" >&2; exit 1; }
  # NETUI_SRC/NETUI_VERSION are exported at dispatch for the feed Makefile.
  # Quiet make hides failing patches; on failure rerun at -j1 V=s so the log shows why.
  (cd "$tree" && { make -j"$(nproc)" world || { make -j1 V=s world; exit 1; }; })
  local dtb
  dtb=$(find "$tree"/build_dir/target-*/linux-airoha_an7581 -name image-an7581-gemtek_xr1710g-ubi.dtb | head -n1)
  [ -n "$dtb" ] || { echo "dtb not found: image-an7581-gemtek_xr1710g-ubi.dtb" >&2; exit 1; }
  "$REPO/scripts/check-ubi-size.sh" "$dtb"
  mkdir -p "$work/out"
  cp -R "$tree"/bin/targets/airoha/an7581/. "$work/out/"
}

# Feed Makefile reads these in every stage (prepare, config, build).
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  set -- "$1" "$(cd "$2" && pwd)"
  export NETUI_SRC="$2/netui-src" NETUI_VERSION="${NETUI_TAG#v}"
fi

case "${1:-}" in
  prepare) [ -n "${2:-}" ] || { echo "usage: build.sh prepare <WORK>" >&2; exit 2; }; prepare "$2" ;;
  config) [ -n "${2:-}" ] || { echo "usage: build.sh config <WORK>" >&2; exit 2; }; config "$2" ;;
  build) [ -n "${2:-}" ] || { echo "usage: build.sh build <WORK>" >&2; exit 2; }; build "$2" ;;
  *) echo "usage: build.sh prepare|config|build <WORK>" >&2; exit 2 ;;
esac
