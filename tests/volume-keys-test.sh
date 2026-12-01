#!/usr/bin/env bash
# Checks the evdev row parser used by the Ally volume keys.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
source "$repo/hosts/ally/volume-keys.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# 24-byte input_event: 16 fields of timestamp, type, code, value.
event() {
  printf '0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 %s %s %s %s %s 0 0 0\n' "$1" "$2" "$3" "$4" "$5"
}

assert_event() {
  local actual
  if ! actual=$(parse_event "$1"); then
    echo "FAIL: row should parse: $1" >&2
    exit 1
  fi
  if [ "$actual" != "$2" ]; then
    echo "FAIL: expected '$2', got '$actual'" >&2
    exit 1
  fi
}

assert_reject() {
  if parse_event "$1" >/dev/null; then
    echo "FAIL: row should be rejected: $1" >&2
    exit 1
  fi
}

# EV_KEY press/release for volume up, down and mute.
assert_event "$(event 1 0 115 0 1)" "115 1"
assert_event "$(event 1 0 114 0 1)" "114 1"
assert_event "$(event 1 0 113 0 1)" "113 1"
assert_event "$(event 1 0 115 0 0)" "115 0"

# Not EV_KEY (type 2 = EV_REL), short row, empty row.
assert_reject "$(event 2 0 115 0 1)"
assert_reject "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 115 0 1 0 0"
assert_reject ""

# in_gaming_mode must look for the gamescope process, not the wrapper script.
pgrep() {
  printf '%s\n' "$*" >> "$tmp/pgrep-calls"
  return "${PGREP_RC:-1}"
}
PGREP_RC=0
if ! in_gaming_mode; then
  echo "FAIL: in_gaming_mode should be true when gamescope exists" >&2
  exit 1
fi
grep -Fq -- '-x gamescope|gamescope-wl' "$tmp/pgrep-calls" || {
  echo "FAIL: in_gaming_mode does not search for gamescope/gamescope-wl" >&2
  exit 1
}
PGREP_RC=1
if in_gaming_mode; then
  echo "FAIL: in_gaming_mode should be false without gamescope" >&2
  exit 1
fi

# Holding must jump to the end, not just keep stepping.
wpctl() {
  printf '%s\n' "$*" >> "$tmp/wpctl-calls"
}
hold_full 115
grep -Fq -- 'set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1.0' "$tmp/wpctl-calls" || {
  echo "FAIL: hold up should set volume to 100%" >&2
  exit 1
}
hold_full 114
grep -Fq -- 'set-volume @DEFAULT_AUDIO_SINK@ 0' "$tmp/wpctl-calls" || {
  echo "FAIL: hold down should set volume to 0%" >&2
  exit 1
}

echo "volume-keys test OK"
