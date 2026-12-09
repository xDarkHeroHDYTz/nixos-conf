#!/usr/bin/env bash
# Valida la configuración de niri con niri validate sin construir la generación completa.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
niri_config="$repo/home/niri/aesthetics.nix"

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
  # El atributo source es una derivación que genera config.kdl;
  # nix build construye solo esa derivación, no todo el sistema.
  config_file=$(nix build "$repo#nixosConfigurations.pc.config.home-manager.users.lisandro.xdg.configFile.\"niri-config\".source" --print-out-paths --no-link)

  if [ -z "$config_file" ] || [ ! -f "$config_file" ]; then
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