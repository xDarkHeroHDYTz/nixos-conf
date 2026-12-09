#!/usr/bin/env bash
# Compila y ejecuta el test del escritor de shaders de modo nocturno.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

x11_dev="${X11_DEV_PREFIX:-$(nix build --no-link --print-out-paths nixpkgs#libx11.dev)}"
x11_lib="${X11_LIB_PREFIX:-$(nix build --no-link --print-out-paths nixpkgs#libx11.out)}"
x11_proto="${X11_PROTO_PREFIX:-$(nix build --no-link --print-out-paths nixpkgs#xorgproto)}"
wayland_dev="${WAYLAND_DEV_PREFIX:-$(nix build --no-link --print-out-paths nixpkgs#wayland.dev)}"

"${CC:-cc}" -std=c11 -Wall -Wextra -Werror -Wno-unused-function \
  -I"$x11_dev/include" -I"$x11_proto/include" -I"$wayland_dev/include" \
  -L"$x11_lib/lib" -Wl,-rpath,"$x11_lib/lib" \
  -o "$tmp/night-mode-bridge-test" \
  "$repo/tests/night-mode-bridge-test.c" -lX11 -lm

"$tmp/night-mode-bridge-test"
