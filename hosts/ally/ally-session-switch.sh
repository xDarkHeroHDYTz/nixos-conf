#!/usr/bin/env bash
# ally-session-switch: privileged session switch helper.
#
# Runs as root through steamos-session-select@<target>.service.
#
# 1. Records the requested session in /run (cleared on boot, so Gaming Mode is
#    always the boot default).
# 2. Stops the running desktop session and makes sure no compositor keeps the
#    DRM device busy.
# 3. Restarts the display manager. Its ExecStartPre rewrites the SDDM autologin
#    session, so SDDM logs the user straight into the requested session.
set -uo pipefail

TARGET="${1:-}"
CONF_SCRIPT="${2:-}"
USER_NAME="lisandro"
USER_UID="1000"
RUNTIME_DIR="/run/user/${USER_UID}"
STATE_FILE="/run/ally-session"

log() { logger -t ally-session-switch -- "$*"; }

case "$TARGET" in
  desktop | plasma | kde)
    TARGET=desktop
    SESSION="plasma.desktop"
    ;;
  gaming | gamescope | steam)
    TARGET=gaming
    SESSION="steam.desktop"
    ;;
  *)
    echo "Usage: $0 <desktop|gaming>" >&2
    exit 2
    ;;
esac

log "Switch requested: ${TARGET} (${SESSION})"

# Remember the choice for the next display-manager start and refresh the SDDM
# autologin override right away (SDDM may re-login before the restart below).
printf '%s\n' "$TARGET" > "$STATE_FILE"
if [ -n "$CONF_SCRIPT" ]; then
  "$CONF_SCRIPT" || log "WARNING: could not write SDDM session override"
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
  desktop) OLD_COMPOSITOR='gamescope|gamescopereaper|steam-gamescope' ;;
  gaming) OLD_COMPOSITOR='kwin_wayland|plasmashell|startplasma-wayland' ;;
esac

if [ -n "${sid:-}" ]; then
  log "Terminating graphical session ${sid}"
  # gamescope-wl often ignores SIGTERM and makes systemd wait the full 10 s
  # stop timeout, which makes the switch feel stuck. Terminate the session and
  # force the old compositor out after a short grace period.
  loginctl terminate-session "$sid" >/dev/null 2>&1 &
  terminate_pid=$!
  sleep 1
  pkill -KILL -u "$USER_NAME" -f "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
  wait "$terminate_pid" 2>/dev/null || true
fi

# Belt and braces: make sure nothing from the old session keeps DRM busy.
pkill -KILL -u "$USER_NAME" -f "$OLD_COMPOSITOR" >/dev/null 2>&1 || true
if [ "$TARGET" = "desktop" ]; then
  pkill -KILL -u "$USER_NAME" -x steam >/dev/null 2>&1 || true
  pkill -KILL -u "$USER_NAME" -f 'steamwebhelper' >/dev/null 2>&1 || true
fi

# Restart the display manager. ExecStartPre rewrites the SDDM autologin
# session based on /run/ally-session, and Relogin=true logs the user in again.
log "Restarting display-manager for ${SESSION}"
systemctl restart display-manager.service

log "Switch to ${TARGET} complete"
