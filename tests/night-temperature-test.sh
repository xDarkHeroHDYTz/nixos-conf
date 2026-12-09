#!/usr/bin/env bash
# Compila y ejecuta el test de la temperatura del shader de modo nocturno.
# Obtiene gcc vía nix si no está disponible en PATH (no asume herramientas del sistema).
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Obtener gcc vía nix si no está en PATH; así el test es autocontenido.
if ! command -v cc &>/dev/null; then
  exec nix shell nixpkgs#gcc -c bash "$0" "$@"
fi

"${CC:-cc}" -std=c11 -Wall -Wextra -Werror \
  -o "$tmp/night-temperature-test" \
  "$repo/tests/night-temperature-test.c" -lm

"$tmp/night-temperature-test"
