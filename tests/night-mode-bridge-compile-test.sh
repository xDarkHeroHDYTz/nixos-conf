#!/usr/bin/env bash
# Verifica que night-mode-bridge.c compile contra el protocolo gamescope_reshade.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
src="$repo/system/services/steam-session"

# El shader usa ReShade::BackBuffer y PostProcessVS; sin este include gamescope
# rechaza el efecto al parsearlo.
if ! grep -q '^#include "ReShade.fxh"' "$src/night-mode.fx"; then
  echo "FAIL: night-mode.fx debe incluir ReShade.fxh" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

nixbuild() { nix build --no-link --print-out-paths "$1"; }

x11_dev="${X11_DEV_PREFIX:-$(nixbuild nixpkgs#libx11.dev)}"
x11_proto="${X11_PROTO_PREFIX:-$(nixbuild nixpkgs#xorgproto)}"
wayland_dev="${WAYLAND_DEV_PREFIX:-$(nixbuild nixpkgs#wayland.dev)}"

if command -v wayland-scanner &>/dev/null; then
  scanner=$(command -v wayland-scanner)
else
  scanner="$(nixbuild nixpkgs#wayland-scanner)/bin/wayland-scanner"
fi

"$scanner" client-header "$src/gamescope-reshade.xml" \
  "$tmp/gamescope-reshade-client-protocol.h"

# Solo compila (sin enlazar): basta para detectar errores de API y de tipos
"${CC:-cc}" -std=gnu11 -Wall -Wextra -Werror -c \
  -I"$tmp" -I"$x11_dev/include" -I"$x11_proto/include" -I"$wayland_dev/include" \
  -o "$tmp/night-mode-bridge.o" \
  "$src/night-mode-bridge.c"

# Prueba la fórmula de temperatura que usa el daemon.
cat > "$tmp/night-mode-math-test.c" <<'EOF'
#include <assert.h>
#include "night-mode-math.h"

int main(void)
{
    assert(night_mode_temperature(0.0f) == 6500.0f);
    assert(night_mode_temperature(0.5f) == 5000.0f);
    assert(night_mode_temperature(1.0f) == 3500.0f);
    return 0;
}
EOF
"${CC:-cc}" -std=gnu11 -Wall -Wextra -Werror -I"$src" \
  -o "$tmp/night-mode-math-test" "$tmp/night-mode-math-test.c"
"$tmp/night-mode-math-test"

echo "night-mode-bridge compile and math check OK"