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
  local timeout=15
  local count=0
  while [[ $count -lt $timeout ]]; do
    if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -qE "gamescope|kwin"; then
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

  # 3. Esperar liberación DRM (gamescope)
  log "Waiting for DRM release (gamescope)..."
  wait_for_drm_release

  # 3b. Matar cualquier proceso restante que pueda retener DRM
  log "Cleaning up processes holding DRM..."
  pkill -9 -u "$USER" -f "kwin\|plasmashell\|gamescope" 2>/dev/null || true
  sleep 2

  # 2. Terminar sesión gráfica para liberar DRM completamente
  log "Terminating user graphical session to release DRM..."
  loginctl terminate-user "$USER" 2>/dev/null || true
  sleep 3

  # 3. Cambiar sesión por defecto a Plasma
  if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
    steamosctl set-default-desktop-session plasma.desktop 2>/dev/null || true
  fi

  # 4. Iniciar Plasma con variables Wayland correctas
  log "Starting Plasma session with Wayland environment..."
  
  # Asegurar que las variables de entorno estén configuradas para Wayland
  export QT_QPA_PLATFORM=wayland
  export QT_QPA_PLATFORMTHEME=kde
  export QT_IM_MODULE=maliit
  export QT_QPA_PLATFORMTHEME=kde
  export GDK_BACKEND=wayland
  export KWIN_IM_SHOW_ALWAYS=1
  export XDG_CURRENT_DESKTOP=KDE
  export XDG_SESSION_DESKTOP=KDE
  export XDG_SESSION_TYPE=wayland
  
  # Iniciar Plasma dentro de la misma sesión de usuario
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
  local timeout=15
  local count=0
  while [[ $count -lt 15 ]]; do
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

# Configurar variables de entorno para Wayland
export QT_QPA_PLATFORM=wayland
export QT_QPA_PLATFORMTHEME=kde
export QT_IM_MODULE=maliit
export QT_QPA_PLATFORMTHEME=kde
export GDK_BACKEND=wayland
export KWIN_IM_SHOW_ALWAYS=1
export XDG_CURRENT_DESKTOP=KDE
export XDG_SESSION_DESKTOP=KDE
export XDG_SESSION_TYPE=wayland

# Usar steamosctl si está disponible, sino fallback a systemctl
if command -v steamosctl >/dev/null 2>&1; then
  HAS_STEAMOSCTL=1
else
  HAS_STEAMOSCTL=0
fi

log() {
  logger -t "steamos-session-select" "$1"
  echo "[$(date)] $1"
}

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
  local timeout=15
  local count=0
  while [[ $count -lt 15 ]]; do
    if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -qE "gamescope|kwin"; then
      return 0
    fi
    sleep 1
    count=$((count + 1))
  done
  log "WARNING: DRM still in use after 15 seconds"
  return 1
}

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

case "$TARGET" in
  desktop)
    log "Switching to Desktop Mode (Plasma)"

    # 1. Detener gamescope
    log "Stopping steam-gamescope.service..."
    systemctl --user stop steam-gamescope.service 2>/dev/null || true

    # 2. Matar procesos gamescope
    log "Killing remaining gamescope processes..."
    pkill -9 -f gamescope 2>/dev/null || true
    pkill -9 -f "steam.*-tenfoot" 2>/dev/null || true

    # 3. Esperar liberación DRM (gamescope)
    log "Waiting for DRM release (gamescope)..."
    local timeout=15
    local count=0
    while [[ $count -lt 15 ]]; do
      if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -q gamescope; then
        break
      fi
      sleep 1
      count=$((count + 1))
    done

    # 3b. Limpiar procesos que retengan DRM
    pkill -9 -u "$USER" -f "kwin\|plasmashell\|gamescope" 2>/dev/null || true
    sleep 2

    # 2. Terminar sesión gráfica para liberar DRM completamente
    log "Terminating user graphical session to release DRM..."
    loginctl terminate-user "$USER" 2>/dev/null || true
    sleep 3

    # 3. Cambiar sesión por defecto a Plasma
    if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
      steamosctl set-default-desktop-session plasma.desktop 2>/dev/null || true
    fi

    # 4. Configurar variables de entorno Wayland
    export QT_QPA_PLATFORM=wayland
    export QT_QPA_PLATFORMTHEME=kde
    export QT_IM_MODULE=maliit
    export QT_QPA_PLATFORMTHEME=kde
    export GDK_BACKEND=wayland
    export KWIN_IM_SHOW_ALWAYS=1
    export XDG_CURRENT_DESKTOP=KDE
    export XDG_SESSION_DESKTOP=KDE
    export XDG_SESSION_TYPE=wayland

    # 5. Iniciar Plasma
    log "Starting Plasma session..."
    systemctl --user start plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true

    # 6. Guardar preferencia
    echo "plasma" > "/home/$USER/.config/ally-default-session"

    log "Desktop mode initiated - Plasma started within same session"
    ;;

  gaming|gamescope)
    log "Switching to Gaming Mode (Steam Gamescope)"

    # Detener Plasma
    log "Stopping Plasma session..."
    systemctl --user stop plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
    pkill -9 -f "kwin_wayland\|plasmashell" 2>/dev/null || true

    # Esperar liberación DRM
    local timeout=15
    local count=0
    while [[ $count -lt 15 ]]; do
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
    ;;

  *)
    echo "Usage: $0 <desktop|gaming|gamescope>"
    exit 1
    ;;
esac