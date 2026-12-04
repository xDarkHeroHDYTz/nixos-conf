#!/usr/bin/env bash
# Verifica que la configuración de niri generada por home-manager sea válida.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
niri_config="$repo/home/niri/aesthetics.nix"

# Extrae la configuración de niri del archivo Nix y valida con niri validate
echo "Validating niri config structure..."

# Verifica que no haya matchers inválidos conocidos
if grep -q 'is-fullscreen' "$niri_config"; then
  echo "FAIL: found invalid matcher 'is-fullscreen' (does not exist in niri)"
  exit 1
fi

# Verifica sintaxis básica de window-rules
if ! grep -q 'variable-refresh-rate' "$niri_config"; then
  echo "WARN: no variable-refresh-rate rules found"
fi

# Valida el config.kdl generado. En CI se pasa NIRI_CONFIG desde la generación
# de Home Manager; localmente se usa el config instalado si existe.
if [ -n "${NIRI_CONFIG:-}" ]; then
  kdl_config="$NIRI_CONFIG"
  if [ ! -f "$kdl_config" ]; then
    echo "FAIL: NIRI_CONFIG not found: $kdl_config" >&2
    exit 1
  fi
else
  kdl_config="${XDG_CONFIG_HOME:-$(getent passwd lisandro | cut -d: -f6)/.config}/niri/config.kdl"
fi

validated=0
if [ -f "$kdl_config" ]; then
  if ! command -v niri &>/dev/null; then
    echo "FAIL: niri not in PATH (run in nix shell nixpkgs#niri)" >&2
    exit 1
  fi
  if ! niri validate --config "$kdl_config"; then
    echo "FAIL: niri validate rejected $kdl_config" >&2
    exit 1
  fi
  echo "niri validate: OK"
  validated=1
else
  echo "SKIP: niri config.kdl not found at $kdl_config (run home-manager switch first)"
fi

if [ "$validated" -eq 1 ]; then
  echo "niri config basic validation OK"
fi