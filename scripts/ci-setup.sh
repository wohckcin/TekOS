#!/usr/bin/env bash
# CI runner prep: free disk and install OpenWrt build deps, dtc and rsync.
set -euo pipefail
sudo rm -rf /usr/share/dotnet /opt/ghc /usr/local/lib/android /opt/hostedtoolcache/CodeQL
sudo apt-get update -qq
sudo apt-get install -y -qq build-essential clang flex bison g++ gawk gcc-multilib gettext git \
  libncurses-dev libssl-dev python3-setuptools python3-pyelftools libelf-dev rsync swig unzip \
  zlib1g-dev file wget zstd device-tree-compiler
df -h / | tail -n1
