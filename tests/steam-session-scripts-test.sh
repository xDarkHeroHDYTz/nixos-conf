#!/usr/bin/env bash
# Prueba los dos scripts chicos del cambio de sesión: el selector de target y
# el drop-in de SDDM. El script principal (session-switch.sh) tiene su propio test.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host="${TEST_HOST:-pc}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Usuario principal desde la config NixOS (system.primaryUser), override con TEST_USER
if [ -z "${TEST_USER:-}" ]; then
  TEST_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.system.primaryUser" 2>/dev/null || echo "lisandro")
fi

mock="$tmp/mock"
mkdir -p "$mock"
calls="$tmp/calls"
log="$tmp/log"

cat > "$mock/systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_CALLS"
EOF

cat > "$mock/logger" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
EOF

chmod +x "$mock/systemctl" "$mock/logger"

fail() {
  echo "$*" >&2
  exit 1
}

assert_eq() {
  [ "$1" = "$2" ] || fail "expected '$2', got '$1'"
}

selector="$tmp/steamos-session-select"
sed 's/@desktopSession@/plasma/g; s/@gamingSession@/steam/g' \
  "$repo/system/services/steam-session/steamos-session-select.sh" > "$selector"

run_selector() {
  : > "$calls"
  : > "$log"
  PATH="$mock:$PATH" MOCK_CALLS="$calls" MOCK_LOG="$log" bash "$selector" "$@"
}

for target in desktop plasma kde; do
  run_selector "$target"
  assert_eq "$(cat "$calls")" "start steamos-session-select@desktop.service"
done

for target in gaming gamescope steam; do
  run_selector "$target"
  assert_eq "$(cat "$calls")" "start steamos-session-select@gaming.service"
done

: > "$calls"
if PATH="$mock:$PATH" MOCK_CALLS="$calls" bash "$selector" >/dev/null 2>&1; then
  fail "selector accepted no argument"
fi
[ ! -s "$calls" ] || fail "selector touched systemctl without an argument"

: > "$calls"
if PATH="$mock:$PATH" MOCK_CALLS="$calls" bash "$selector" nonsense >/dev/null 2>&1; then
  fail "selector accepted an unknown target"
fi
[ ! -s "$calls" ] || fail "selector touched systemctl for an unknown target"

sddm="$repo/system/services/steam-session/sddm-session-conf.sh"
state="$tmp/steam-session"
conf_dir="$tmp/sddm.conf.d"
conf="$conf_dir/zzz-steam-session.conf"

run_sddm() {
  : > "$log"
  PATH="$mock:$PATH" MOCK_LOG="$log" STATE_FILE="$state" SDDM_CONF_DIR="$conf_dir" \
    bash "$sddm" "$@"
}

assert_conf() {
  assert_eq "$(grep -x 'Session=.*' "$conf")" "Session=$1"
  assert_eq "$(grep -x 'User=.*' "$conf")" "User=$2"
  assert_eq "$(grep -x 'Relogin=.*' "$conf")" "Relogin=true"
}

for choice in desktop plasma kde; do
  printf '%s\n' "$choice" > "$state"
  run_sddm plasma steam "$TEST_USER"
  assert_conf plasma.desktop "$TEST_USER"
done

printf 'gaming\n' > "$state"
run_sddm plasma steam "$TEST_USER"
assert_conf steam.desktop "$TEST_USER"

rm -f "$state"
run_sddm plasma steam "$TEST_USER"
assert_conf steam.desktop "$TEST_USER"

printf 'unknown\n' > "$state"
run_sddm plasma steam "$TEST_USER"
assert_conf steam.desktop "$TEST_USER"

printf 'desktop\n' > "$state"
run_sddm kde gamescope "$TEST_USER"
assert_conf kde.desktop "$TEST_USER"

printf 'gaming\n' > "$state"
run_sddm kde gamescope "$TEST_USER"
assert_conf gamescope.desktop "$TEST_USER"

rm -f "$conf"
if run_sddm plasma steam 2>/dev/null; then
  fail "sddm script accepted a missing user"
fi
[ ! -e "$conf" ] || fail "sddm script wrote a file without a user"

echo "steam-session-scripts test OK"
