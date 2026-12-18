#!/usr/bin/env bash
# Valida la configuración de Umbriel con umbriel config validate sin construir
# el sistema.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host="${UMBRIEL_HOST:-pc}"
# Usuario principal desde la config NixOS (host.primaryUser), override con UMBRIEL_USER
if [ -z "${UMBRIEL_USER:-}" ]; then
  UMBRIEL_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.host.primaryUser" 2>/dev/null || echo "lisandro")
fi

# Allow manual override via UMBRIEL_CONFIG
if [ -n "${UMBRIEL_CONFIG:-}" ]; then
  [ -f "$UMBRIEL_CONFIG" ] || { echo "FAIL: UMBRIEL_CONFIG not found: $UMBRIEL_CONFIG" >&2; exit 1; }
  config_file="$UMBRIEL_CONFIG"
else
  echo "Building Umbriel config.toml (nix build, no system build)..."
  config_file=$(nix build --no-link --print-out-paths \
    "$repo#nixosConfigurations.${host}.config.home-manager.users.${UMBRIEL_USER}.xdg.configFile.\"umbriel/config.toml\".source")

  if [ ! -s "$config_file" ]; then
    echo "FAIL: could not obtain Umbriel config.toml from nix build" >&2
    exit 1
  fi
fi

echo "Validating with umbriel..."
if command -v umbriel &>/dev/null; then
  umbriel config validate -c "$config_file"
else
  nix run nixpkgs#umbriel -- config validate -c "$config_file"
fi

echo "Umbriel config validation OK"
