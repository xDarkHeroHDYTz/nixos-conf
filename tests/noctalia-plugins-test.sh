#!/usr/bin/env bash
# Verifica que Noctalia no ignore plugins habilitados por API incompatible.
# `noctalia config validate` sale 0 aunque ignore un plugin, así que hay que
# revisar su salida.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host="${NOCTALIA_HOST:-pc}"
# Usuario principal desde la config NixOS (system.primaryUser), override con NOCTALIA_USER
if [ -z "${NOCTALIA_USER:-}" ]; then
  NOCTALIA_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.system.primaryUser" 2>/dev/null || echo "lisandro")
fi

# Obtener binario de noctalia: solo esa derivación, no todo el sistema.
if [ -n "${NOCTALIA_BIN:-}" ]; then
  bin="$NOCTALIA_BIN"
  [ -x "$bin" ] || { echo "FAIL: NOCTALIA_BIN not executable: $bin" >&2; exit 1; }
else
  echo "Obteniendo binario de noctalia (nix build, solo paquete noctalia)..."
  bin_prefix=$(nix build nixpkgs#noctalia --print-out-paths --no-link)
  bin="$bin_prefix/bin/noctalia"
  [ -x "$bin" ] || { echo "FAIL: noctalia binary not found at $bin" >&2; exit 1; }
fi

# Obtener config de noctalia: solo esa derivación, no todo el sistema.
if [ -n "${NOCTALIA_CONFIG:-}" ]; then
  config="$NOCTALIA_CONFIG"
  [ -f "$config" ] || { echo "FAIL: NOCTALIA_CONFIG not found: $config" >&2; exit 1; }
else
  echo "Obteniendo config de noctalia para $host (nix build, un solo archivo)..."
  config=$(nix build "$repo#nixosConfigurations.${host}.config.home-manager.users.${NOCTALIA_USER}.xdg.configFile.\"noctalia/config.toml\".source" --print-out-paths --no-link)
  [ -f "$config" ] || { echo "FAIL: could not obtain noctalia config.toml for host $host" >&2; exit 1; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home" "$tmp/state" "$tmp/config"

# HOME/XDG temporales para no mezclar settings.toml ni plugins del usuario.
if ! HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/config" \
  "$bin" config validate "$config" > "$tmp/out" 2>&1; then
  cat "$tmp/out" >&2
  echo "FAIL: noctalia config validate failed" >&2
  exit 1
fi

if grep -Eq 'ignoring plugin|targets plugin API' "$tmp/out"; then
  cat "$tmp/out" >&2
  echo "FAIL: Noctalia ignored an enabled plugin (plugin API incompatible)" >&2
  exit 1
fi

echo "noctalia plugins test OK"
