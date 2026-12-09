#!/usr/bin/env bash
# Verifica que la configuración de niri generada por home-manager sea válida.
# Valida el KDL sin requerir build completo si ya existe; si no, evalúa el módulo niri.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
niri_config="$repo/home/niri/aesthetics.nix"

# Verifica matchers inválidos conocidos
if grep -q 'is-fullscreen' "$niri_config"; then
  echo "FAIL: found invalid matcher 'is-fullscreen' (does not exist in niri)"
  exit 1
fi

# Busca el KDL generado
kdl_config=""

if [ -n "${NIRI_CONFIG:-}" ]; then
  # Pasado desde CI (build HM generation)
  [ -f "$NIRI_CONFIG" ] || { echo "FAIL: NIRI_CONFIG not found: $NIRI_CONFIG" >&2; exit 1; }
  kdl_config="$NIRI_CONFIG"
elif [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl" ]; then
  # Config local instalada
  kdl_config="${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl"
elif [ -f "/home/lisandro/.config/niri/config.kdl" ]; then
  # Fallback a usuario conocido
  kdl_config="/home/lisandro/.config/niri/config.kdl"
fi

if [ -z "$kdl_config" ]; then
  echo "SKIP: niri config.kdl not found (run 'home-manager switch' or set NIRI_CONFIG)"
  exit 77
fi

echo "Validating with niri..."
if command -v niri &>/dev/null; then
  niri validate --config "$kdl_config"
else
  nix run nixpkgs#niri -- validate --config "$kdl_config"
fi

echo "niri config validation OK"