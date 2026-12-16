#!/usr/bin/env bash
# Configura los targets de InputPlumber al arrancar.
#
# session-switch.sh solo cambia los targets durante un cambio de sesión
# (desktop↔gaming), no en el boot. Al reiniciar, InputPlumber inicia con el
# perfil por defecto (deck-uhid), pero si la última sesión fue desktop, Steam
# puede tener cached el mando Xbox y no reconocer deck-uhid en gaming.
#
# Lee /run/steam-session si existe (cambio pendiente), si no asume gaming
# (default de arranque en steam-session.nix: defaultSession = gamingSession).
set -uo pipefail

STATE_FILE="${STATE_FILE:-/run/steam-session}"

if [ -f "$STATE_FILE" ]; then
  TARGET="$(cat "$STATE_FILE")"
else
  TARGET="gaming"
fi

case "$TARGET" in
  desktop) targets=(xbox-series mouse keyboard) ;;
  *) targets=(deck-uhid mouse keyboard) ;;
esac

# systemd solo garantiza que inputplumber.service arrancó; el objeto D-Bus
# CompositeDevice0 puede aparecer un poco después. Reintentar evita que un
# arranque lento deje los targets por defecto y Steam no vea deck-uhid.
for attempt in $(seq 1 30); do
  if busctl call org.shadowblip.InputPlumber \
    /org/shadowblip/InputPlumber/CompositeDevice0 \
    org.shadowblip.Input.CompositeDevice SetTargetDevices as \
    "${#targets[@]}" "${targets[@]}"; then
    exit 0
  fi
  if [ "$attempt" -lt 30 ]; then
    sleep 1
  fi
done

echo "inputplumber-gaming-targets: CompositeDevice0 not ready after 30s" >&2
exit 1
