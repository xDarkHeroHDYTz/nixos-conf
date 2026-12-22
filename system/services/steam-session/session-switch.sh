#!/usr/bin/env bash
# steam-session-switch: ayudante privilegiado para cambiar entre Gaming Mode y
# Desktop Mode. Corre como root vía steamos-session-select@<target>.service.
#
# 1. Registra el modo pedido en /run (se limpia al arrancar, así Gaming Mode es
#    siempre el predeterminado).
# 2. Detiene la sesión actual y asegura que el compositor viejo libere DRM.
# 3. Detiene y vuelve a arrancar el display manager; su ExecStartPre reescribe
#    el autologin de SDDM, así el usuario vuelve a entrar en el modo pedido.
#
# Argumentos: <target> <sddm-conf-script> <desktop-session> <gaming-session> <user>
set -uo pipefail

TARGET="${1:-}"
CONF_SCRIPT="${2:-}"
DESKTOP_SESSION_NAME="${3:-plasma}"
GAMING_SESSION_NAME="${4:-steam}"
USER_NAME="${5:-}"
STATE_FILE="${STATE_FILE:-/run/steam-session}"

log() { logger -t steam-session-switch -- "$*"; }

# Expone exactamente una identidad de gamepad. Steam necesita deck-uhid en Gaming
# Mode; Plasma necesita un mando Xbox (xbox-series) en Desktop Mode para que el
# módulo Game Controller lo detecte correctamente.
set_input_plumber_targets() {
  local target="$1"
  local -a targets
  case "$target" in
    desktop) targets=(xbox-series mouse keyboard) ;;
    *) targets=(deck-uhid mouse keyboard) ;;
  esac
  log "Setting InputPlumber targets for ${target}: ${targets[*]}"
  busctl call org.shadowblip.InputPlumber \
    /org/shadowblip/InputPlumber/CompositeDevice0 \
    org.shadowblip.Input.CompositeDevice SetTargetDevices as \
    "${#targets[@]}" "${targets[@]}" || log "WARNING: could not set InputPlumber targets"
}

if [ -z "$USER_NAME" ]; then
  echo "Usage: $0 <desktop|gaming> <conf-script> <desktop-session> <gaming-session> <user>" >&2
  exit 2
fi

case "$TARGET" in
  desktop | plasma | kde)
    TARGET=desktop
    SESSION="${DESKTOP_SESSION_NAME}.desktop"
    ;;
  gaming | gamescope | steam)
    TARGET=gaming
    SESSION="${GAMING_SESSION_NAME}.desktop"
    ;;
  *)
    echo "Usage: $0 <desktop|gaming>" >&2
    exit 2
    ;;
esac

if ! USER_UID="$(id -u "$USER_NAME")"; then
  log "ERROR: unknown user ${USER_NAME}"
  exit 2
fi

# Un solo cambio a la vez: un segundo pedido (Steam + icono de escritorio) se
# descarta en vez de competir por /run y el display manager.
LOCK_FILE="${LOCK_FILE:-${STATE_FILE}.lock}"
exec 9>"$LOCK_FILE"
flock -n 9
lock_status=$?
if [ "$lock_status" -eq 1 ]; then
  log "Another session switch is already running; ignoring ${TARGET}"
  exit 0
elif [ "$lock_status" -ne 0 ]; then
  log "ERROR: could not acquire session lock (flock status ${lock_status})"
  exit 1
fi

log "Switch requested: ${TARGET} (${SESSION}) for ${USER_NAME}"

# Recuerda la elección para el próximo arranque del display manager y actualiza
# el override de autologin de SDDM ya mismo (SDDM puede re-loguear si el usuario
# cierra la sesión). El script SDDM lee este archivo, así que el valor nuevo debe
# escribirse primero; guardá el anterior para restaurarlo si el switch falla.
PREV_STATE="$(cat "$STATE_FILE" 2>/dev/null || true)"
printf '%s\n' "$TARGET" > "$STATE_FILE" || {
  log "ERROR: could not write ${STATE_FILE}"
  exit 1
}
if [ -n "$CONF_SCRIPT" ]; then
  "$CONF_SCRIPT" "$DESKTOP_SESSION_NAME" "$GAMING_SESSION_NAME" "$USER_NAME" || {
    log "ERROR: could not write SDDM session override"
    if [ -n "$PREV_STATE" ]; then
      printf '%s\n' "$PREV_STATE" > "$STATE_FILE" || true
    else
      rm -f "$STATE_FILE"
    fi
    exit 1
  }
fi

# Termina la sesión gráfica (seat0) del usuario. Las sesiones SSH son otra
# sesión y no se tocan.
sid="$(loginctl list-sessions --no-legend 2>/dev/null |
  awk -v u="$USER_NAME" '$3 == u && $4 == "seat0" { print $1; exit }')"

# Pará el display manager antes de terminar la sesión. Con Relogin=true, SDDM
# arranca una sesión nueva en cuanto muere la vieja; si después reiniciáramos el
# display manager, mataríamos esa sesión recién creada y KWin quedaría huérfano,
# sin acceso a DRM/input.
systemctl stop display-manager.service || {
  log "ERROR: could not stop display-manager"
  if [ -n "$PREV_STATE" ]; then
    printf '%s\n' "$PREV_STATE" > "$STATE_FILE" || true
  else
    rm -f "$STATE_FILE"
  fi
  if [ -n "$CONF_SCRIPT" ]; then
    "$CONF_SCRIPT" "$DESKTOP_SESSION_NAME" "$GAMING_SESSION_NAME" "$USER_NAME" ||
      log "ERROR: could not restore SDDM session override"
  fi
  exit 1
}

# Solo tiene que irse el compositor del modo *viejo*. Apuntar solo a ese
# (en vez de a todos los nombres de compositor) evita matar una sesión que SDDM
# ya pudo haber reiniciado.
case "$TARGET" in
  desktop) OLD_COMPOSITOR='gamescope|gamescope-wl|gamescopereaper' ;;
  # comm se trunca a 15 caracteres, así que startplasma-wayland aparece como startplasma-way.
  gaming) OLD_COMPOSITOR='kwin_wayland|plasmashell|startplasma-way' ;;
esac

if [ -n "${sid:-}" ]; then
  log "Terminating graphical session ${sid}"
  # gamescope-wl suele ignorar SIGTERM y hace que systemd espere los 10 s
  # completos de stop, lo que hace que el switch se sienta trabado. Terminá la
  # sesión y forzá la salida del compositor viejo tras un breve período de gracia.
  loginctl terminate-session "$sid" >/dev/null 2>&1 &
  terminate_pid=$!
  sleep 1
  # -x matchea solo el nombre del proceso, así que una ruta con "gamescope" es segura.
  pkill -KILL -u "$USER_NAME" -x "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
  wait "$terminate_pid" 2>/dev/null || true
fi

# Por las dudas: asegurate de que nada de la sesión vieja siga ocupando DRM.
pkill -KILL -u "$USER_NAME" -x "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
if [ "$TARGET" = "desktop" ]; then
  pkill -KILL -u "$USER_NAME" -x steam >/dev/null 2>&1 || true
  pkill -KILL -u "$USER_NAME" -x steamwebhelper >/dev/null 2>&1 || true
fi

# El user manager sobrevive a los cambios de sesión y conserva el entorno de
# la sesión anterior (sin WAYLAND_DISPLAY/DISPLAY) y una sesión logind de tipo
# "manager" sin seat. KWin y los servicios de Plasma arrancan desde ahí sin
# acceso a DRM/input. Pararlo fuerza a que el próximo login cree un manager
# limpio, como en un arranque normal.
log "Stopping user manager for ${USER_NAME}"
systemctl stop "user@${USER_UID}.service" || log "WARNING: could not stop user@${USER_UID}.service"

set_input_plumber_targets "$TARGET"

# Arranca el display manager. ExecStartPre reescribe la sesión de autologin
# de SDDM según /run/steam-session y Relogin=true vuelve a loguear al usuario.
log "Starting display-manager for ${SESSION}"
if ! systemctl start display-manager.service; then
  log "ERROR: could not start display-manager; rolling back"
  if [ -n "$PREV_STATE" ]; then
    printf '%s\n' "$PREV_STATE" > "$STATE_FILE" || true
  else
    rm -f "$STATE_FILE"
  fi
  if [ -n "$CONF_SCRIPT" ]; then
    "$CONF_SCRIPT" "$DESKTOP_SESSION_NAME" "$GAMING_SESSION_NAME" "$USER_NAME" ||
      log "ERROR: could not restore SDDM session override"
  fi
  # El mapping se cambió antes del arranque; si la sesión anterior vuelve, el
  # gamepad también tiene que volver a ese modo.
  set_input_plumber_targets "${PREV_STATE:-gaming}"
  if systemctl start display-manager.service; then
    log "Switch to ${TARGET} failed; previous session restored"
  else
    log "ERROR: could not start display-manager after rollback"
  fi
  exit 1
fi

log "Switch to ${TARGET} complete"
