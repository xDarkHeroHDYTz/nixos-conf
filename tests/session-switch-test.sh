#!/usr/bin/env bash
# Smoke test de session-switch.sh con comandos externos mockeados.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/system/services/steam-session/session-switch.sh"
host="${TEST_HOST:-pc}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mock="$tmp/bin"
mkdir -p "$mock"

# Usuario principal desde la config NixOS (system.primaryUser), override con TEST_USER
if [ -z "${TEST_USER:-}" ]; then
  TEST_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.system.primaryUser" 2>/dev/null || echo "lisandro")
fi

# El script real usa /run por defecto; los tests sobreescriben STATE_FILE por llamada.
test_script="$script"

cat > "$mock/id" <<'EOF'
#!/usr/bin/env bash
echo 1000
EOF
cat > "$mock/logger" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
EOF
cat > "$mock/loginctl" <<EOF
#!/usr/bin/env bash
if [ "\${1:-}" = "list-sessions" ]; then
  echo "1 1000 \$TEST_USER seat0"
fi
EOF
cat > "$mock/runuser" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$mock/pkill" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_CALLS"
exit 0
EOF
cat > "$mock/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$mock/systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_CALLS"
if [ "${FAIL_RESTART:-0}" = "1" ] && [ "${1:-}" = "restart" ]; then
  exit 1
fi
if [ "${FAIL_RESTART_ONCE:-0}" = "1" ] && [ "${1:-}" = "restart" ] \
  && [ ! -e "$MOCK_ONCE" ]; then
  : > "$MOCK_ONCE"
  exit 1
fi
EOF
cat > "$mock/busctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_TARGETS"
EOF
real_flock=$(command -v flock)
cat > "$mock/flock" <<EOF
#!/usr/bin/env bash
if [ "\${FAIL_FLOCK:-0}" = "1" ]; then
  exit 2
fi
exec "$real_flock" "\$@"
EOF
chmod +x "$mock"/*

cat > "$tmp/fail-conf" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$tmp/fail-conf"

run_switch() {
  : > "$tmp/log"
  : > "$tmp/calls"
  : > "$tmp/targets"
  MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
    PATH="$mock:$PATH" FAIL_RESTART="$1" STATE_FILE="$tmp/steam-session" \
    bash "$test_script" desktop "" plasma steam "$TEST_USER"
}

# Éxito: se reinicia display-manager y se reporta el switch completo.
run_switch 0
grep -q '^restart display-manager.service$' "$tmp/calls"
grep -Fq -- "-KILL -u $TEST_USER -x gamescope|gamescope-wl|gamescopereaper" "$tmp/calls"
if grep -Fq -- ' -f ' "$tmp/calls"; then
  echo "pkill must use -x, not -f" >&2
  exit 1
fi
grep -q 'Switch to desktop complete' "$tmp/log"
grep -q 'SetTargetDevices as 3 xbox-series mouse keyboard' "$tmp/targets"
[ "$(cat "$tmp/steam-session")" = "desktop" ] || {
  echo "state file should record desktop" >&2
  exit 1
}

# Gaming Mode: Steam vuelve a tener su único controlador deck-uhid.
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  PATH="$mock:$PATH" STATE_FILE="$tmp/steam-session" \
  bash "$test_script" gaming "" plasma steam "$TEST_USER"
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$tmp/targets"
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "state file should record gaming" >&2
  exit 1
}

# Fallo: sin mensaje de éxito y con código de salida distinto de cero.
printf 'gaming\n' > "$tmp/steam-session"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" PATH="$mock:$PATH" FAIL_RESTART=1 \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should fail when display-manager restart fails" >&2
  exit 1
fi
grep -q 'ERROR: could not restart display-manager' "$tmp/log"
if grep -q 'complete' "$tmp/log"; then
  echo "switch reported success after failure" >&2
  exit 1
fi
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "failed switch should restore the previous state" >&2
  exit 1
}
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$tmp/targets" || {
  echo "failed switch should restore the gaming controller mapping" >&2
  exit 1
}

# Un fallo transitorio de restart se reintenta con la sesión anterior.
printf 'gaming\n' > "$tmp/steam-session"
rm -f "$tmp/restart-once"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  MOCK_ONCE="$tmp/restart-once" PATH="$mock:$PATH" FAIL_RESTART_ONCE=1 \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should still fail after a transient restart failure" >&2
  exit 1
fi
grep -q 'Switch to desktop failed; previous session restored' "$tmp/log"
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "transient failure should restore the previous state" >&2
  exit 1
}
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$tmp/targets" || {
  echo "transient failure should restore the gaming controller mapping" >&2
  exit 1
}
[ "$(grep -c '^restart display-manager.service$' "$tmp/calls")" = "2" ] || {
  echo "transient failure should retry display-manager once" >&2
  exit 1
}

# Fallo: escribir el override de SDDM falla y no se toca ningún servicio.
printf 'gaming\n' > "$tmp/steam-session"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" PATH="$mock:$PATH" \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "$tmp/fail-conf" plasma steam "$TEST_USER"; then
  echo "switch should fail when SDDM override write fails" >&2
  exit 1
fi
grep -q 'ERROR: could not write SDDM session override' "$tmp/log"
if [ -s "$tmp/calls" ]; then
  echo "switch continued after SDDM override failure" >&2
  exit 1
fi
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "SDDM override failure should restore the previous state" >&2
  exit 1
}

# Dos switches a la vez: el segundo debe salir sin tocar nada.
(
  flock -n 9 || exit 1
  : > "$tmp/lock-held"
  while [ ! -e "$tmp/lock-release" ]; do sleep 0.05; done
) 9>"$tmp/steam-session.lock" &
locker=$!
for _ in $(seq 1 100); do
  [ -e "$tmp/lock-held" ] && break
  sleep 0.05
done
[ -e "$tmp/lock-held" ] || {
  echo "locker did not acquire the lock" >&2
  exit 1
}
run_switch 0
grep -q 'Another session switch is already running' "$tmp/log" || {
  echo "concurrent switch should be rejected by the lock" >&2
  exit 1
}
if [ -s "$tmp/calls" ] || [ -s "$tmp/targets" ]; then
  echo "concurrent switch must not touch services" >&2
  exit 1
fi
: > "$tmp/lock-release"
wait "$locker"

# flock roto: debe fallar, no fingir que hay otro switch.
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  PATH="$mock:$PATH" FAIL_FLOCK=1 STATE_FILE="$tmp/steam-session" \
  bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should fail when flock errors" >&2
  exit 1
fi
grep -q 'ERROR: could not acquire session lock' "$tmp/log" || {
  echo "flock failure should be logged as an error" >&2
  exit 1
}
if [ -s "$tmp/calls" ] || [ -s "$tmp/targets" ]; then
  echo "flock failure must not touch services" >&2
  exit 1
fi

echo "session-switch smoke test OK"
