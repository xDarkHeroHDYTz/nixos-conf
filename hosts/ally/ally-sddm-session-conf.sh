#!/usr/bin/env bash
# ally-sddm-session-conf: ExecStartPre for display-manager.service.
#
# Writes an SDDM drop-in that overrides the autologin session, so the same
# display manager can boot either Gaming Mode or Desktop Mode depending on the
# last request recorded in /run/ally-session (absent after boot => Gaming Mode).
set -eu

choice="$(cat /run/ally-session 2>/dev/null || true)"

case "$choice" in
  desktop | plasma | kde) session="plasma.desktop" ;;
  *) session="steam.desktop" ;;
esac

mkdir -p /etc/sddm.conf.d

printf '[Autologin]\nSession=%s\nUser=lisandro\nRelogin=true\n' "$session" \
  > /etc/sddm.conf.d/zzz-ally-session.conf

logger -t ally-sddm-session-conf -- "SDDM autologin session set to ${session}"
