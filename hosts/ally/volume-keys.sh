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

# El servicio de usuario puede arrancar sin XDG_RUNTIME_DIR; se deriva del UID.
export PIPEWIRE_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# En la Ally el proceso de Gamescope se llama gamescope-wl, no gamescope.
in_gaming_mode() { pgrep -x 'gamescope|gamescope-wl' > /dev/null; }

# wpctl requiere el sink como primer argumento. `|| true` evita que un fallo
# transitorio de PipeWire corte el listener por el `set -e` del wrapper.
set_volume() { wpctl set-volume @DEFAULT_AUDIO_SINK@ "$1" || true; }
toggle_mute() { wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle || true; }

step() {
  case $1 in
    115) set_volume 5%+ ;;
    114) set_volume 5%- ;;
  esac
}

# Mantener la tecla ~0.6s salta al máximo/mínimo en vez de ir paso a paso.
hold_full() {
  case $1 in
    115) set_volume 1.0 ;;
    114) set_volume 0 ;;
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
  local dev="${VOLUME_KEYS_DEV:-/dev/input/ally-volume-keys}" code value row parsed held=0 ticks=0 delay=3600 rc reader_pid held_since now
  local tick_delay="${HOLD_TICK_DELAY:-0.15}"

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
  # coreutils 9.4 (CI) almacena la entrada hasta EOF; -i0 la entrega por línea.
  # stdbuf es opcional: si no está disponible, se usa od directamente (puede
  # bufferizar, pero en producción coreutils siempre lo incluye).
  STDBUF="$(command -v stdbuf 2>/dev/null || true)"
  if [ -z "$STDBUF" ]; then
    for p in /usr/bin/stdbuf /run/current-system/sw/bin/stdbuf /nix/var/nix/profiles/default/bin/stdbuf; do
      [ -x "$p" ] && STDBUF="$p" && break
    done
  fi
  if [ -n "$STDBUF" ]; then
    exec 3< <("$STDBUF" -i0 -o0 od -An -v -tu1 -w24 < "$dev")
  else
    exec 3< <(od -An -v -tu1 -w24 < "$dev")
  fi
  # PID de od: si sigue vivo, un read fallido fue timeout; si murió, fue EOF.
  reader_pid=$!

  while :; do
    if IFS= read -r -t "$delay" -u 3 row; then
      if ! parsed=$(parse_event "$row"); then
        continue
      fi
      read -r code value <<< "$parsed"
      if [ "$value" -eq 0 ]; then # soltar
        if [ "$held" -eq "$code" ]; then
          held=0
          ticks=0
          delay=3600
        fi
        continue
      fi
      case $code in
        113 | 114 | 115) in_gaming_mode || continue ;;
        *) continue ;;
      esac
      if [ "$code" -eq 113 ]; then
        toggle_mute
        continue
      fi
      held=$code
      held_since=${EPOCHREALTIME//[.,]/}
      ticks=0
      delay="$tick_delay"
      step "$code"
    else
      rc=$?
      # Bash puede devolver 1 tanto en timeout como en EOF; no usar rc para
      # distinguirlos. Si od sigue vivo fue un timeout de retención; si murió,
      # el dispositivo se desconectó y hay que soltar la tecla.
      if [ "$held" -eq 0 ] && [ "$rc" -le 128 ]; then
        break
      fi
      if [ "$held" -ne 0 ] && in_gaming_mode; then
        if kill -0 "$reader_pid" 2>/dev/null; then
          ticks=$((ticks + 1))
          if [ "$ticks" -ge 4 ]; then
            hold_full "$held"
            held=0
            delay=3600
          else
            step "$held"
          fi
        else
          # En EOF no hay más timeouts; si la tecla estuvo apretada al menos
          # 1 s, se considera pulsación larga; si no, se descarta.
          now=${EPOCHREALTIME//[.,]/}
          if [ $((now - held_since)) -ge 1000000 ]; then
            hold_full "$held"
          fi
          held=0
          ticks=0
          delay=3600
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
