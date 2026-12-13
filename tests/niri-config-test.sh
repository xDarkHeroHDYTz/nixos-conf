#!/usr/bin/env bash
# Valida la configuración de niri con niri validate sin construir nada.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
niri_config="$repo/home/niri/aesthetics.nix"
host="${NIRI_HOST:-pc}"
# Usuario principal desde la config NixOS (host.primaryUser), override con NIRI_USER
if [ -z "${NIRI_USER:-}" ]; then
  NIRI_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.host.primaryUser" 2>/dev/null || echo "lisandro")
fi

# Verifica matchers inválidos conocidos
if grep -q 'is-fullscreen' "$niri_config"; then
  echo "FAIL: found invalid matcher 'is-fullscreen' (does not exist in niri)" >&2
  exit 1
fi

# Allow manual override via NIRI_CONFIG
if [ -n "${NIRI_CONFIG:-}" ]; then
  [ -f "$NIRI_CONFIG" ] || { echo "FAIL: NIRI_CONFIG not found: $NIRI_CONFIG" >&2; exit 1; }
  config_file="$NIRI_CONFIG"
else
  echo "Evaluating niri config.kdl (nix eval, no system build)..."
  # El atributo finalConfig es el KDL renderizado como texto; nix eval
  # devuelve directamente el string, sin construir ninguna derivación.
  config_file=$(mktemp)
  trap 'rm -f "$config_file"' EXIT
  nix eval --raw "$repo#nixosConfigurations.${host}.config.home-manager.users.${NIRI_USER}.programs.niri.finalConfig" > "$config_file"

  if [ ! -s "$config_file" ]; then
    echo "FAIL: could not obtain niri config.kdl from nix eval" >&2
    exit 1
  fi
fi

echo "Validating with niri..."
if command -v niri &>/dev/null; then
  niri validate --config "$config_file"
else
  nix run nixpkgs#niri -- validate --config "$config_file"
fi

echo "niri config validation OK"
