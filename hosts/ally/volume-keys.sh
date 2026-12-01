# shellcheck shell=bash
# Volume keys for Gaming Mode. Included by writeShellApplication, which
# provides bash, wireplumber, coreutils and procps in PATH.
#
# Steam's Game Mode volume OSD reacts to the keys but its CEF audio service
# only implements the actual change on SteamOS, so nothing happens here. The EC
# reports the keys as ordinary keys on the AT keyboard, which nothing grabs, so
# we adjust the sink ourselves.
#
# shortcut: the device is found by the AT keyboard's name and needs the user in
# the "input" group; revisit if the EC ever moves the keys elsewhere.

# Gamescope's process name is gamescope-wl on the Ally, not gamescope.
in_gaming_mode() { pgrep -x 'gamescope|gamescope-wl' > /dev/null; }

step() {
  case $1 in
    115) wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    114) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
  esac
}

# Holding the key for ~0.6s jumps to the top/bottom instead of stepping.
hold_full() {
  case $1 in
    115) wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1.0 ;;
    114) wpctl set-volume @DEFAULT_AUDIO_SINK@ 0 ;;
  esac
}

# od keeps the 24-byte input_event structs aligned and line buffering makes
# each one readable on its own, so the read timeout in main doubles as a
# "still held" tick. The EC sends one press and one release only, hence the
# software ramp instead of relying on kernel autorepeat.
#
# Fields: sec(0-7) usec(8-15) type(16-17) code(18-19) value(20-23).
parse_event() {
  local -a f
  read -r -a f <<< "$1"
  [ "${#f[@]}" -eq 24 ] || return 1
  [ $(( f[16] + f[17] * 256 )) -eq 1 ] || return 1 # EV_KEY
  printf '%s %s\n' "$(( f[18] + f[19] * 256 ))" "${f[20]}"
}

main() {
  local dev='' name code value row parsed held=0 ticks=0 delay=3600 rc

  for name in /sys/class/input/event*/device/name; do
    if [ "$(< "$name")" = "AT Translated Set 2 keyboard" ]; then
      dev=/dev/input/$(basename "$(dirname "$(dirname "$name")")")
    fi
  done
  [ -n "$dev" ] || { echo "no AT keyboard found" >&2; exit 1; }

  # The gamescope process only exists in Gaming Mode; in Desktop Mode Plasma
  # already handles these keys.
  exec 3< <(stdbuf -oL od -An -v -tu1 -w24 < "$dev")

  while :; do
    if IFS= read -r -t "$delay" -u 3 row; then
      if ! parsed=$(parse_event "$row"); then
        continue
      fi
      read -r code value <<< "$parsed"
      if [ "$value" -eq 0 ]; then # release
        held=0
        ticks=0
        delay=3600
        continue
      fi
      case $code in
        113 | 114 | 115) in_gaming_mode || continue ;;
        *) continue ;;
      esac
      if [ "$code" -eq 113 ]; then
        wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
        continue
      fi
      held=$code
      ticks=0
      delay=0.15
      step "$code"
    else
      rc=$?
      [ "$rc" -gt 128 ] || break # EOF: device gone, systemd restarts us
      if [ "$held" -ne 0 ] && in_gaming_mode; then
        ticks=$((ticks + 1))
        if [ "$ticks" -ge 4 ]; then
          hold_full "$held"
          held=0
          delay=3600
        else
          step "$held"
        fi
      else
        held=0
        ticks=0
        delay=3600
      fi
    fi
  done
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main "$@"
fi
