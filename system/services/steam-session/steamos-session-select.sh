#!/usr/bin/env bash
# steamos-session-select: request a switch between Gaming Mode and Desktop Mode.
#
# Called by Steam (Big Picture -> Power -> Switch to Desktop) and usable
# manually. The real work is done by the root unit
# steamos-session-select@<target>.service, because switching sessions requires
# restarting the display manager (and therefore root privileges).
set -euo pipefail

usage() {
  echo "Usage: $(basename "$0") <desktop|gaming>" >&2
  exit 1
}

[ $# -ge 1 ] || usage

case "$1" in
  *desk* | *kde* | *@desktopSession@*) target=desktop ;;
  *gam* | *gamescope* | *@gamingSession@*) target=gaming ;;
  *) usage ;;
esac

logger -t steamos-session-select -- "Session switch requested: $target"

exec systemctl start "steamos-session-select@${target}.service"
