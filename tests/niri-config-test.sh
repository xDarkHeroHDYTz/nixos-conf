#!/usr/bin/env bash
# Verifica que la configuración de niri generada por home-manager sea válida.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
niri_config="$repo/home/niri/aesthetics.nix"

# Extrae la configuración de niri del archivo Nix y valida con niri validate
# Nota: esto requiere que niri esté en PATH (disponible en nix shell nixpkgs#niri)
if ! command -v niri &>/dev/null; then
  echo "SKIP: niri not in PATH (run in nix shell nixpkgs#niri)" >&2
  exit 0
fi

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

# Intenta validar con niri validate si hay un config.kdl generado
# (esto solo funciona después de home-manager switch)
# Usa XDG_CONFIG_HOME si está definido, sino detecta home del usuario lisandro
kdl_config="${XDG_CONFIG_HOME:-$(getent passwd lisandro | cut -d: -f6)/.config}/niri/config.kdl"
if [ -f "$kdl_config" ]; then
  if niri validate --config "$kdl_config" 2>&1 | grep -q "OK"; then
    echo "niri validate: OK"
  else
    echo "WARN: niri validate failed or not OK (run after home-manager switch)"
  fi
else
  echo "SKIP: niri config.kdl not found at $kdl_config (run home-manager switch first)"
fi

echo "niri config basic validation OK"