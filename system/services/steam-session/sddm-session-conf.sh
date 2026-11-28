#!/usr/bin/env bash
# steam-session-sddm-conf: ExecStartPre for display-manager.service.
#
# Writes an SDDM drop-in that overrides the autologin session, so the same
# display manager can boot either Gaming Mode or Desktop Mode depending on the
# last request recorded in /run/steam-session (absent after boot => Gaming).
#
# Arguments: <desktop-session> <gaming-session> <user>
set -eu

DESKTOP_SESSION_NAME="${1:-plasma}"
GAMING_SESSION_NAME="${2:-steam}"
USER_NAME="${3:-}"

if [ -z "$USER_NAME" ]; then
  echo "Usage: $0 <desktop-session> <gaming-session> <user>" >&2
  exit 2
fi

choice="$(cat /run/steam-session 2>/dev/null || true)"

case "$choice" in
  desktop | plasma | kde) session="${DESKTOP_SESSION_NAME}.desktop" ;;
  *) session="${GAMING_SESSION_NAME}.desktop" ;;
esac

mkdir -p /etc/sddm.conf.d

printf '[Autologin]\nSession=%s\nUser=%s\nRelogin=true\n' "$session" "$USER_NAME" \
  > /etc/sddm.conf.d/zzz-steam-session.conf

logger -t steam-session-sddm-conf -- "SDDM autologin session set to ${session}"
