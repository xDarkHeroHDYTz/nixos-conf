#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-}"
USER="lisandro"

log() {
  logger -t "steamos-session-select" "$1"
  echo "[$(date)] $1"
}

# Usar steamosctl si está disponible, sino fallback a systemctl
if command -v steamosctl >/dev/null 2>&1; then
  HAS_STEAMOSCTL=1
else
  HAS_STEAMOSCTL=0
fi

wait_for_drm_release() {
  local timeout=10
  local count=0
  while [[ $count -lt $timeout ]]; do
    if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -q gamescope; then
      return 0
    fi
    sleep 1
    count=$((count + 1))
  done
  log "WARNING: DRM still in use after $timeout seconds"
  return 1
}

switch_to_desktop() {
  log "Switching to Desktop Mode (Plasma)"

  # 1. Detener gamescope
  log "Stopping steam-gamescope.service..."
  systemctl --user stop steam-gamescope.service 2>/dev/null || true

  # 2. Matar procesos gamescope
  log "Killing remaining gamescope processes..."
  pkill -9 -f gamescope 2>/dev/null || true
  pkill -9 -f "steam.*-tenfoot" 2>/dev/null || true

  # 3. Esperar liberación DRM
  log "Waiting for DRM release..."
  wait_for_drm_release

  # 4. Limpiar procesos que retengan DRM
  pkill -9 -u "$USER" -f "kwin\|plasmashell\|gamescope" 2>/dev/null || true
  sleep 1

  # 5. Cambiar sesión por defecto a Plasma
  if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
    steamosctl set-default-desktop-session plasma.desktop 2>/dev/null || true
  fi

  # 6. Iniciar Plasma dentro de la misma sesión de usuario
  log "Starting Plasma session..."
  systemctl --user start plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true

  # 6. Guardar preferencia
  echo "plasma" > "/home/$USER/.config/ally-default-session"

  log "Desktop mode initiated - Plasma started within same session"
}

switch_to_gaming() {
  log "Switching to Gaming Mode (Steam Gamescope)"

  # Detener Plasma
  log "Stopping Plasma session..."
  systemctl --user stop plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
  pkill -9 -f "kwin_wayland\|plasmashell" 2>/dev/null || true

  # Esperar liberación DRM
  local timeout=10
  local count=0
  while [[ $count -lt 10 ]]; do
    if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -q kwin; then
      break
    fi
    sleep 1
    count=$((count + 1))
  done

  # Cambiar sesión por defecto a Gaming
  if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
    steamosctl set-default-desktop-session steam.desktop 2>/dev/null || true
  fi

  # Iniciar gamescope
  log "Starting gamescope session..."
  systemctl --user start steam-gamescope.service 2>/dev/null || true
  echo "gamescope" > "/home/$USER/.config/ally-default-session"
}

case "$TARGET" in
  desktop)
    switch_to_desktop
    ;;
  gaming|gamescope)
    switch_to_gaming
    ;;
  *)
    echo "Usage: $0 <desktop|gaming|gamescope>"
    exit 1
    ;;
esac