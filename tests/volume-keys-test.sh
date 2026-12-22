#!/usr/bin/env bash
# Verifica el parser de filas evdev y el bucle principal de las teclas de volumen.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
source "$repo/hosts/ally/volume-keys.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# input_event de 24 bytes: 16 campos de timestamp, type, code, value.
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

# pulsación/liberación EV_KEY para volumen arriba, abajo y mute.
assert_event "$(event 1 0 115 0 1)" "115 1"
assert_event "$(event 1 0 114 0 1)" "114 1"
assert_event "$(event 1 0 113 0 1)" "113 1"
assert_event "$(event 1 0 115 0 0)" "115 0"

# No EV_KEY (type 2 = EV_REL), fila corta, fila vacía.
assert_reject "$(event 2 0 115 0 1)"
assert_reject "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 115 0 1 0 0"
assert_reject ""

# in_gaming_mode debe buscar el proceso de gamescope, no el script wrapper.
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
  echo "FAIL: in_gaming_mode does not search for gamescope/gamescope-wl with -x" >&2
  exit 1
}
PGREP_RC=1
if in_gaming_mode; then
  echo "FAIL: in_gaming_mode should be false without gamescope" >&2
  exit 1
fi

# Los comandos de audio deben ir directo a wpctl con el sink por defecto.
wpctl() {
  printf '%s\n' "$*" >> "$tmp/wpctl-calls"
}

assert_wpctl() {
  grep -Fq -- "$1" "$tmp/wpctl-calls" || {
    echo "FAIL: expected wpctl call: $1" >&2
    exit 1
  }
}

step 115
assert_wpctl 'set-volume @DEFAULT_AUDIO_SINK@ 5%+'
step 114
assert_wpctl 'set-volume @DEFAULT_AUDIO_SINK@ 5%-'

# Mantener debe saltar al extremo, no solo seguir paso a paso.
hold_full 115
assert_wpctl 'set-volume @DEFAULT_AUDIO_SINK@ 1.0'
hold_full 114
assert_wpctl 'set-volume @DEFAULT_AUDIO_SINK@ 0'

toggle_mute
assert_wpctl 'set-mute @DEFAULT_AUDIO_SINK@ toggle'

# --- Mock de od para el bucle principal ------------------------------
# `exec cat` reemplaza el proceso de bash por cat: reenvía stdin a stdout
# sin buffering de bash y flushea inmediatamente al pipe del script.
mkdir -p "$tmp/bin"
cat > "$tmp/bin/od" <<'EOF'
#!/usr/bin/env bash
exec cat
EOF
chmod +x "$tmp/bin/od"

cat > "$tmp/bin/wpctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_WPCTL"
EOF
cat > "$tmp/bin/pgrep" <<'EOF'
#!/usr/bin/env bash
exit "${GAMING_RC:-0}"
EOF
chmod +x "$tmp/bin/wpctl" "$tmp/bin/pgrep"

run_loop() {
  local name=$1 gaming=$2 hold=$3
  shift 3
  local dev="$tmp/dev-$name"
  mkfifo "$dev"
  : > "$tmp/wpctl-$name"

  # Iniciar el script de volumen PRIMERO (en background). Se bloqueará en
  # `read` esperando datos del FIFO. Así od ya está listo para leer cuando el
  # writer escriba, evitando la carrera donde el writer cierra el FIFO antes
  # de que od abra para lectura.
  PATH="$tmp/bin:$PATH" MOCK_WPCTL="$tmp/wpctl-$name" GAMING_RC="$gaming" \
    VOLUME_KEYS_DEV="$dev" HOLD_TICK_DELAY="${HOLD_TICK_DELAY:-0.15}" \
    bash "$repo/hosts/ally/volume-keys.sh" &
  local script_pid=$!

  # Pequeña espera para que el script inicie od y abra el FIFO para lectura.
  sleep 0.2

  # El writer escribe eventos evdev en formato od (24 campos) a stdout
  # (conectado al FIFO por ") > "$dev"") y mantiene el FIFO abierto durante
  # el hold.
  (
    for ev in "$@"; do
      case "$ev" in
        press:*)
          printf '0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 %s 0 1 0 0 0\n' "${ev#press:}" ;;
        release:*)
          printf '0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 0 %s 0 0 0 0 0\n' "${ev#release:}" ;;
      esac
    done
    # Espera a que el bucle principal procese la pulsación antes del hold.
    if [ "$gaming" = 0 ]; then
      for _ in {1..100}; do
        [ -s "$tmp/wpctl-$name" ] && break
        sleep 0.1
      done
      if [ ! -s "$tmp/wpctl-$name" ]; then
        echo "FAIL: el bucle principal no procesó la pulsación" >&2
        kill "$script_pid" 2>/dev/null
        exit 1
      fi
    fi
    sleep "$hold"
  ) > "$dev" &
  local writer=$!

  wait "$writer"
  wait "$script_pid"
}

# Mantener pulsada: un paso inmediato y luego el salto al máximo.
# Usa HOLD_TICK_DELAY=0.05 para que 4 ticks = 0.2 s.
export HOLD_TICK_DELAY=0.05
run_loop hold 0 3 press:115
grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 5%+' "$tmp/wpctl-hold" || {
  echo "FAIL: press should step the volume" >&2
  exit 1
}
grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 1.0' "$tmp/wpctl-hold" || {
  echo "FAIL: hold should jump to max" >&2
  exit 1
}

# Soltar otra tecla no debe cancelar la retención de volumen.
run_loop other-release 0 3 press:115 release:113
grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 1.0' "$tmp/wpctl-other-release" || {
  echo "FAIL: releasing another key must not cancel the volume hold" >&2
  exit 1
}

# Soltar antes del umbral no debe disparar el salto.
run_loop release 0 0.3 press:115 release:115
grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 5%+' "$tmp/wpctl-release" || {
  echo "FAIL: release case should still step once" >&2
  exit 1
}
if grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 1.0' "$tmp/wpctl-release"; then
  echo "FAIL: release before the threshold must not jump to max" >&2
  exit 1
fi

# El fin de archivo (EOF) inmediato con la tecla apretada (dispositivo
# desconectado) no debe contar como pulsación mantenida: no puede saltar al
# máximo.
run_loop eof 0 0 press:115
grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 5%+' "$tmp/wpctl-eof" || {
  echo "FAIL: EOF case should still apply the initial step" >&2
  exit 1
}
if grep -Fq 'set-volume @DEFAULT_AUDIO_SINK@ 1.0' "$tmp/wpctl-eof"; then
  echo "FAIL: EOF while held must not jump to max" >&2
  exit 1
fi

# Mute no debe cambiar el volumen.
run_loop mute 0 0.3 press:113
grep -Fq 'set-mute @DEFAULT_AUDIO_SINK@ toggle' "$tmp/wpctl-mute" || {
  echo "FAIL: mute key should toggle mute" >&2
  exit 1
}
if grep -Fq 'set-volume' "$tmp/wpctl-mute"; then
  echo "FAIL: mute key must not change volume" >&2
  exit 1
fi

run_loop desktop 1 0.3 press:115
if [ -s "$tmp/wpctl-desktop" ]; then
  echo "FAIL: volume keys must be ignored outside Gaming Mode" >&2
  exit 1
fi

echo "volume-keys test OK"
