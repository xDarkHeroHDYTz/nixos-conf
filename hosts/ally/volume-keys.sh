# shellcheck shell=bash
# Teclas de volumen para Gaming Mode. Lo incluye writeShellApplication, que
# provee bash, wireplumber, coreutils y procps en PATH.
#
# El OSD de volumen de Game Mode de Steam reacciona a las teclas, pero su
# servicio de audio CEF solo implementa el cambio real en SteamOS, así que acá
# no pasa nada. El EC reporta las teclas como teclas comunes en el teclado AT,
# que nadie captura, así que ajustamos el sink nosotros.
#
# shortcut: el dispositivo se busca por el nombre del teclado AT y requiere que
# el usuario esté en el grupo "input"; revisar si el EC mueve las teclas.

# En la Ally el proceso de Gamescope se llama gamescope-wl, no gamescope.
in_gaming_mode() { pgrep -x 'gamescope|gamescope-wl' > /dev/null; }

# Ejecuta wpctl con sink @DEFAULT_AUDIO_SINK@ y si falla, intenta con pactl como fallback.
wpctl_or_pactl() {
  local cmd=$1
  shift
  # wpctl requiere sink ID como primer argumento
  if ! wpctl "$cmd" @DEFAULT_AUDIO_SINK@ "$@" 2>/dev/null; then
    # Fallback a pactl si wpctl falla (ej. sink no disponible)
    local sink
    sink=$(pactl get-default-sink 2>/dev/null) || return 1
    case $cmd in
      set-volume)
        case $1 in
          5%+) pactl set-sink-volume "$sink" +5% ;;
          5%-) pactl set-sink-volume "$sink" -5% ;;
          1.0) pactl set-sink-volume "$sink" 100% ;;
          0) pactl set-sink-volume "$sink" 0% ;;
        esac ;;
      set-mute)
        pactl set-sink-mute "$sink" toggle ;;
    esac
  fi
}

step() {
  case $1 in
    115) wpctl_or_pactl set-volume 5%+ ;;
    114) wpctl_or_pactl set-volume 5%- ;;
  esac
}

# Mantener la tecla ~0.6s salta al máximo/mínimo en vez de ir paso a paso.
hold_full() {
  case $1 in
    115) wpctl_or_pactl set-volume 1.0 ;;
    114) wpctl_or_pactl set-volume 0 ;;
  esac
}

# od mantiene alineadas las structs input_event de 24 bytes y el line buffering
# hace que cada una se lea sola, así que el timeout de lectura en main también
# sirve como tick de "sigue apretada". El EC manda un press y un release, de ahí
# el ramp por software en vez de depender del autorepeat del kernel.
#
# Campos: sec(0-7) usec(8-15) type(16-17) code(18-19) value(20-23).
parse_event() {
  local -a f
  read -r -a f <<< "$1"
  [ "${#f[@]}" -eq 24 ] || return 1
  [ $(( f[16] + f[17] * 256 )) -eq 1 ] || return 1 # EV_KEY
  printf '%s %s\n' "$(( f[18] + f[19] * 256 ))" "${f[20]}"
}

main() {
  local dev="/dev/input/ally-volume-keys" code value row parsed held=0 ticks=0 delay=3600 rc

  # El symlink udev se crea en gaming.nix; esperamos a que exista (ExecStartPre + retry).
  # udevadm settle en ExecStartPre cubre la mayoría de casos, pero en arranque muy temprano
  # el dispositivo puede no estar enumerado aún. Reintentamos con backoff.
  for _ in {1..30}; do
    [ -e "$dev" ] && break
    sleep 0.2
  done
  [ -e "$dev" ] || { echo "udev symlink $dev not found after retry" >&2; exit 1; }

  # El proceso de gamescope solo existe en Gaming Mode; en Desktop Mode Plasma
  # ya maneja estas teclas.
  exec 3< <(stdbuf -oL od -An -v -tu1 -w24 < "$dev")

  while :; do
    if IFS= read -r -t "$delay" -u 3 row; then
      if ! parsed=$(parse_event "$row"); then
        continue
      fi
      read -r code value <<< "$parsed"
      if [ "$value" -eq 0 ]; then # soltar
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
        wpctl_or_pactl set-mute
        continue
      fi
      held=$code
      ticks=0
      delay=0.15
      step "$code"
    else
      rc=$?
      [ "$rc" -gt 128 ] || break # EOF: el dispositivo desapareció, systemd nos reinicia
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
