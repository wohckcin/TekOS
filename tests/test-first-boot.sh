#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
F=$HERE/../files

T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/initd"
# stub uci: `uci -q get rpcd.netui` prints "login" iff $T/state exists
cat > "$T/bin/uci" <<S
#!/bin/sh
[ -f "$T/state" ] && echo login
exit 0
S
cat > "$T/bin/netui-passwd" <<S
#!/bin/sh
echo called >> "$T/pw.calls"
cat > "$T/pw.stdin"
[ ! -f "$T/pwfail" ] || exit 1
S
chmod +x "$T/bin/"*
run() { PATH="$T/bin:$PATH" INITD="$T/initd" sh "$1"; }

# 90: fresh device
run "$F/etc/uci-defaults/90-netui-default-login" || fail "90 exit (fresh)"
assert_eq 1 "$(wc -l < "$T/pw.calls" | tr -d ' ')" "netui-passwd call count"
assert_eq "$(printf '12345678\n12345678\n')" "$(cat "$T/pw.stdin")" "stdin"
assert_eq 18 "$(wc -c < "$T/pw.stdin" | tr -d ' ')" "stdin bytes"
# 90: login already exists
rm "$T/pw.calls"; touch "$T/state"
run "$F/etc/uci-defaults/90-netui-default-login" || fail "90 exit (existing)"
[ ! -e "$T/pw.calls" ] || fail "netui-passwd called though rpcd.netui exists"

# 90: netui-passwd fails -> script must fail so it is retried next boot
rm -f "$T/state"; touch "$T/pwfail"
rc=0; run "$F/etc/uci-defaults/90-netui-default-login" || rc=$?
[ "$rc" -ne 0 ] || fail "90 swallowed netui-passwd failure"
touch "$T/state"
run "$F/etc/uci-defaults/90-netui-default-login" || fail "90 exit (existing, after failure case)"
rm "$T/pwfail"

# index.html
html=$(cat "$F/www/index.html")
assert_contains "$html" "/netui/" "index.html"
assert_contains "$html" "/cgi-bin/luci" "index.html"

# 91: fan service
cat > "$T/initd/airoha_fan" <<S
#!/bin/sh
echo "\$@" >> "$T/fan.calls"
S
chmod +x "$T/initd/airoha_fan"
run "$F/etc/uci-defaults/91-fan-service" || fail "91 exit (no fan)"
[ ! -e "$T/fan.calls" ] || fail "airoha_fan called without fan service"
printf '#!/bin/sh\n' > "$T/initd/fan"; chmod +x "$T/initd/fan"
run "$F/etc/uci-defaults/91-fan-service" || fail "91 exit (fan)"
assert_eq disable "$(cat "$T/fan.calls")" "airoha_fan args"
echo "PASS test-first-boot"
