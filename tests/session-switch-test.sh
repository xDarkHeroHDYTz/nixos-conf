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

# Usuario principal desde la config NixOS (host.primaryUser), override con TEST_USER
if [ -z "${TEST_USER:-}" ]; then
  TEST_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.host.primaryUser" 2>/dev/null || echo "lisandro")
fi

# El script real usa /run por defecto; los tests sobreescriben STATE_FILE por llamada.
test_script="$script"

cat > "$mock/id" <<'EOF'
#!/usr/bin/env bash
if [ "${FAIL_ID:-0}" = "1" ]; then
  exit 1
fi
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
if [ "${FAIL_STOP:-0}" = "1" ] && [ "${1:-}" = "stop" ]; then
  exit 1
fi
if [ "${FAIL_START:-0}" = "1" ] && [ "${1:-}" = "start" ]; then
  exit 1
fi
if [ "${FAIL_START_ONCE:-0}" = "1" ] && [ "${1:-}" = "start" ] \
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
cat > "$tmp/record-conf" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_CONF_CALLS"
EOF
chmod +x "$tmp/fail-conf" "$tmp/record-conf"

run_switch() {
  : > "$tmp/log"
  : > "$tmp/calls"
  : > "$tmp/targets"
  MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
    PATH="$mock:$PATH" FAIL_START="$1" STATE_FILE="$tmp/steam-session" \
    bash "$test_script" desktop "" plasma steam "$TEST_USER"
}

# Éxito: se detiene el display-manager, se cambia de sesión y se arranca de nuevo.
run_switch 0
grep -q '^stop display-manager.service$' "$tmp/calls"
grep -q '^start display-manager.service$' "$tmp/calls"
[ "$(grep -c '^start display-manager.service$' "$tmp/calls")" = "1" ] || {
  echo "successful switch should start display-manager exactly once" >&2
  exit 1
}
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

# Usuario inexistente: debe fallar antes de tocar estado o servicios.
printf 'gaming\n' > "$tmp/steam-session"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  PATH="$mock:$PATH" FAIL_ID=1 STATE_FILE="$tmp/steam-session" \
  bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should fail for an unknown user" >&2
  exit 1
fi
grep -q 'ERROR: unknown user' "$tmp/log"
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "unknown user failure must not change the state" >&2
  exit 1
}
if [ -s "$tmp/calls" ] || [ -s "$tmp/targets" ]; then
  echo "unknown user failure must not touch services" >&2
  exit 1
fi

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
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" PATH="$mock:$PATH" FAIL_START=1 \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should fail when display-manager start fails" >&2
  exit 1
fi
grep -q 'ERROR: could not start display-manager' "$tmp/log"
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

# Fallo al detener el display-manager: se restauran estado y override de SDDM.
printf 'gaming\n' > "$tmp/steam-session"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
: > "$tmp/conf-calls"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  MOCK_CONF_CALLS="$tmp/conf-calls" PATH="$mock:$PATH" FAIL_STOP=1 \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "$tmp/record-conf" plasma steam "$TEST_USER"; then
  echo "switch should fail when display-manager stop fails" >&2
  exit 1
fi
grep -q 'ERROR: could not stop display-manager' "$tmp/log"
[ "$(cat "$tmp/steam-session")" = "gaming" ] || {
  echo "stop failure should restore the previous state" >&2
  exit 1
}
[ "$(wc -l < "$tmp/conf-calls")" = "2" ] || {
  echo "stop failure should rewrite the SDDM session override" >&2
  exit 1
}
if grep -q '^start display-manager.service$' "$tmp/calls"; then
  echo "stop failure must not start display-manager" >&2
  exit 1
fi

# Un fallo transitorio de start se reintenta con la sesión anterior.
printf 'gaming\n' > "$tmp/steam-session"
rm -f "$tmp/restart-once"
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  MOCK_ONCE="$tmp/restart-once" PATH="$mock:$PATH" FAIL_START_ONCE=1 \
  STATE_FILE="$tmp/steam-session" bash "$test_script" desktop "" plasma steam "$TEST_USER"; then
  echo "switch should still fail after a transient start failure" >&2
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
[ "$(grep -c '^start display-manager.service$' "$tmp/calls")" = "2" ] || {
  echo "transient failure should retry display-manager start once" >&2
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
