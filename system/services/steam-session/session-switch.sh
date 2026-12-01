#!/usr/bin/env bash
# steam-session-switch: privileged helper to switch between Gaming Mode and
# Desktop Mode. Runs as root through steamos-session-select@<target>.service.
#
# 1. Records the requested mode in /run (cleared on boot, so Gaming Mode is
#    always the boot default).
# 2. Stops the running session and makes sure the old compositor releases DRM.
# 3. Restarts the display manager; its ExecStartPre rewrites the SDDM autologin
#    override, so the user is logged into the requested mode again.
#
# Arguments: <target> <sddm-conf-script> <desktop-session> <gaming-session> <user>
set -uo pipefail

TARGET="${1:-}"
CONF_SCRIPT="${2:-}"
DESKTOP_SESSION_NAME="${3:-plasma}"
GAMING_SESSION_NAME="${4:-steam}"
USER_NAME="${5:-}"
STATE_FILE="/run/steam-session"

log() { logger -t steam-session-switch -- "$*"; }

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

USER_UID="$(id -u "$USER_NAME")"
RUNTIME_DIR="/run/user/${USER_UID}"

log "Switch requested: ${TARGET} (${SESSION}) for ${USER_NAME}"

# Remember the choice for the next display-manager start and refresh the SDDM
# autologin override right away (SDDM may re-login before the restart below).
printf '%s\n' "$TARGET" > "$STATE_FILE"
if [ -n "$CONF_SCRIPT" ]; then
  "$CONF_SCRIPT" "$DESKTOP_SESSION_NAME" "$GAMING_SESSION_NAME" "$USER_NAME" || {
    log "ERROR: could not write SDDM session override"
    exit 1
  }
fi

# Stop Plasma's systemd user targets first: kwin/plasmashell live in the user
# manager, not in the logind session scope, so terminating the session alone
# would leave them holding the DRM device.
if [ -S "${RUNTIME_DIR}/bus" ]; then
  log "Stopping Plasma user targets"
  runuser -u "$USER_NAME" -- env \
    XDG_RUNTIME_DIR="$RUNTIME_DIR" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=${RUNTIME_DIR}/bus" \
    systemctl --user stop plasma-workspace-wayland.target graphical-session.target \
    >/dev/null 2>&1 || true
fi

# Terminate the user's graphical (seat0) logind session. SSH sessions are a
# different session and are left untouched.
sid="$(loginctl list-sessions --no-legend 2>/dev/null |
  awk -v u="$USER_NAME" '$3 == u && $4 == "seat0" { print $1; exit }')"

# Only the compositor of the *old* mode has to go. Targeting just that one
# (instead of every compositor name) avoids killing a session that SDDM may
# already have restarted.
case "$TARGET" in
  desktop) OLD_COMPOSITOR='gamescope|gamescope-wl|gamescopereaper' ;;
  # comm is truncated to 15 chars, so startplasma-wayland appears as startplasma-way.
  gaming) OLD_COMPOSITOR='kwin_wayland|plasmashell|startplasma-way' ;;
esac

if [ -n "${sid:-}" ]; then
  log "Terminating graphical session ${sid}"
  # gamescope-wl often ignores SIGTERM and makes systemd wait the full 10 s
  # stop timeout, which makes the switch feel stuck. Terminate the session and
  # force the old compositor out after a short grace period.
  loginctl terminate-session "$sid" >/dev/null 2>&1 &
  terminate_pid=$!
  sleep 1
  # -x matches the process name only, so a path containing "gamescope" is safe.
  pkill -KILL -u "$USER_NAME" -x "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
  wait "$terminate_pid" 2>/dev/null || true
fi

# Belt and braces: make sure nothing from the old session keeps DRM busy.
pkill -KILL -u "$USER_NAME" -x "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
if [ "$TARGET" = "desktop" ]; then
  pkill -KILL -u "$USER_NAME" -x steam >/dev/null 2>&1 || true
  pkill -KILL -u "$USER_NAME" -x steamwebhelper >/dev/null 2>&1 || true
fi

# Expose exactly one gamepad identity. Steam needs deck-uhid in Gaming Mode;
# Plasma needs a standard SDL gamepad in Desktop Mode.
case "$TARGET" in
  desktop) TARGETS=(gamepad mouse keyboard) ;;
  gaming) TARGETS=(deck-uhid mouse keyboard) ;;
esac
log "Setting InputPlumber targets for ${TARGET}: ${TARGETS[*]}"
busctl call org.shadowblip.InputPlumber \
  /org/shadowblip/InputPlumber/CompositeDevice0 \
  org.shadowblip.Input.CompositeDevice SetTargetDevices as \
  "${#TARGETS[@]}" "${TARGETS[@]}" || log "WARNING: could not set InputPlumber targets"

# Restart the display manager. ExecStartPre rewrites the SDDM autologin
# session based on /run/steam-session, and Relogin=true logs the user in again.
log "Restarting display-manager for ${SESSION}"
systemctl restart display-manager.service || {
  log "ERROR: could not restart display-manager"
  exit 1
}

log "Switch to ${TARGET} complete"
