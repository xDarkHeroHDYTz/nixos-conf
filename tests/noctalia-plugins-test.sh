#!/usr/bin/env bash
# Verifica que Noctalia no ignore plugins habilitados por API incompatible.
# `noctalia config validate` sale 0 aunque ignore un plugin, así que hay que
# revisar su salida.
set -euo pipefail

config="${NOCTALIA_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/noctalia/config.toml}"
bin="${NOCTALIA_BIN:-noctalia}"

if [ ! -f "$config" ]; then
  if [ -n "${NOCTALIA_CONFIG:-}" ]; then
    echo "FAIL: NOCTALIA_CONFIG not found: $config" >&2
    exit 1
  fi
  echo "SKIP: no noctalia config at $config"
  exit 0
fi

if ! command -v "$bin" > /dev/null 2>&1; then
  if [ -n "${NOCTALIA_BIN:-}" ]; then
    echo "FAIL: NOCTALIA_BIN not executable: $bin" >&2
    exit 1
  fi
  echo "SKIP: noctalia not found in PATH"
  exit 0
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
