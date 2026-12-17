#!/usr/bin/env bash
# Usage: check-ubi-size.sh <file.dtb>. Fails unless the "ubi" partition is the UBI 2.0 layout.
set -euo pipefail
want="0x700000 0x1b700000"
[ -f "${1:-}" ] || { echo "usage: check-ubi-size.sh <file.dtb>" >&2; exit 2; }
got=$(dtc -I dtb -O dts "$1" 2>/dev/null | awk '/label = "ubi";/ {f=1} f && /reg = </ {gsub(/.*<|>.*/, ""); print; exit}')
[ "$got" = "$want" ] || { echo "ubi reg is <${got:-none}>, expected <$want> (UBI 2.0)" >&2; exit 1; }
