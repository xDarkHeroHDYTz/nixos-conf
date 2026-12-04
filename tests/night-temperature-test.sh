#!/usr/bin/env bash
# Compila y ejecuta el test de la temperatura del shader de modo nocturno.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"${CC:-cc}" -std=c11 -Wall -Wextra -Werror \
  -o "$tmp/night-temperature-test" \
  "$repo/tests/night-temperature-test.c" -lm

"$tmp/night-temperature-test"
