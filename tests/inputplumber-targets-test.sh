#!/usr/bin/env bash
# El servicio de arranque debe esperar a que InputPlumber publique el dispositivo.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mock="$tmp/bin"
mkdir -p "$mock"
calls="$tmp/calls"
count="$tmp/count"

cat > "$mock/busctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_CALLS"
n=$(cat "$MOCK_COUNT" 2>/dev/null || echo 0)
n=$((n + 1))
printf '%s\n' "$n" > "$MOCK_COUNT"
if [ "${FAIL_BUSCTL:-0}" = "1" ]; then
  exit 1
fi
[ "$n" -ge 3 ]
EOF

cat > "$mock/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

chmod +x "$mock/busctl" "$mock/sleep"

run_targets() {
  : > "$calls"
  : > "$count"
  MOCK_CALLS="$calls" MOCK_COUNT="$count" STATE_FILE="$tmp/state" \
    FAIL_BUSCTL="${FAIL_BUSCTL:-0}" PATH="$mock:$PATH" \
    bash "$repo/hosts/ally/inputplumber-gaming-targets.sh"
}

printf 'gaming\n' > "$tmp/state"
run_targets
[ "$(wc -l < "$calls")" = "3" ] || {
  echo "expected three busctl attempts, got $(wc -l < "$calls")" >&2
  exit 1
}
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$calls"

printf 'desktop\n' > "$tmp/state"
run_targets
grep -q 'SetTargetDevices as 3 xbox-series mouse keyboard' "$calls"

# Arranque limpio sin archivo de estado: el default es gaming.
rm -f "$tmp/state"
run_targets
grep -q 'SetTargetDevices as 3 deck-uhid mouse keyboard' "$calls"

printf 'gaming\n' > "$tmp/state"
if FAIL_BUSCTL=1 run_targets 2>/dev/null; then
  echo "target service should fail when InputPlumber never appears" >&2
  exit 1
fi
[ "$(wc -l < "$calls")" = "30" ] || {
  echo "expected 30 failed attempts, got $(wc -l < "$calls")" >&2
  exit 1
}

echo "inputplumber targets test OK"
