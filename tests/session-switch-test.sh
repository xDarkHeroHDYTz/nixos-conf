#!/usr/bin/env bash
# Smoke test for session-switch.sh with mocked external commands.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/system/services/steam-session/session-switch.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mock="$tmp/bin"
mkdir -p "$mock"

# The real script writes /run; redirect that one state file into the temp dir.
test_script="$tmp/session-switch.sh"
sed "s#STATE_FILE=\"/run/steam-session\"#STATE_FILE=\"$tmp/steam-session\"#" \
  "$script" > "$test_script"

cat > "$mock/id" <<'EOF'
#!/usr/bin/env bash
echo 1000
EOF
cat > "$mock/logger" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_LOG"
EOF
cat > "$mock/loginctl" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = "list-sessions" ]; then
  echo "1 1000 lisandro seat0"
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
EOF
cat > "$mock/busctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_TARGETS"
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
    PATH="$mock:$PATH" FAIL_RESTART="$1" \
    bash "$test_script" desktop "" plasma steam lisandro
}

# Success: display-manager is restarted and the switch is reported complete.
run_switch 0
grep -q '^restart display-manager.service$' "$tmp/calls"
grep -Fq -- '-KILL -u lisandro -x gamescope|gamescope-wl|gamescopereaper' "$tmp/calls"
if grep -Fq -- ' -f ' "$tmp/calls"; then
  echo "pkill must use -x, not -f" >&2
  exit 1
fi
grep -q 'Switch to desktop complete' "$tmp/log"
grep -q 'SetTargetDevices as 3 gamepad mouse keyboard' "$tmp/targets"

# Gaming Mode: Steam gets its single deck-uhid controller again.
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" \
  PATH="$mock:$PATH" \
  bash "$test_script" gaming "" plasma steam lisandro
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$tmp/targets"

# Failure: no success message and a non-zero exit code.
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" PATH="$mock:$PATH" FAIL_RESTART=1 \
  bash "$test_script" desktop "" plasma steam lisandro; then
  echo "switch should fail when display-manager restart fails" >&2
  exit 1
fi
grep -q 'ERROR: could not restart display-manager' "$tmp/log"
if grep -q 'complete' "$tmp/log"; then
  echo "switch reported success after failure" >&2
  exit 1
fi

# Failure: SDDM override write fails and no service is touched.
: > "$tmp/log"
: > "$tmp/calls"
: > "$tmp/targets"
if MOCK_LOG="$tmp/log" MOCK_CALLS="$tmp/calls" MOCK_TARGETS="$tmp/targets" PATH="$mock:$PATH" \
  bash "$test_script" desktop "$tmp/fail-conf" plasma steam lisandro; then
  echo "switch should fail when SDDM override write fails" >&2
  exit 1
fi
grep -q 'ERROR: could not write SDDM session override' "$tmp/log"
if [ -s "$tmp/calls" ]; then
  echo "switch continued after SDDM override failure" >&2
  exit 1
fi

echo "session-switch smoke test OK"
