#!/usr/bin/env bash
# steamos-session-select: pide un cambio entre Gaming Mode y Desktop Mode.
#
# Lo llama Steam (Big Picture -> Power -> Switch to Desktop) y se puede usar a
# mano. El trabajo real lo hace la unit de root
# steamos-session-select@<target>.service, porque cambiar de sesión requiere
# reiniciar el display manager (y por lo tanto privilegios de root).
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
