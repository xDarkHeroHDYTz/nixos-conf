#!/usr/bin/env bash
# Prueba emulator-rom-paths.sh con configs falsas bajo un HOME temporal.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/home/pkgconf/emulator-rom-paths.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home"
home="$HOME"

mkdir -p "$home/.config/PCSX2/inis" "$home/.config/ppsspp/PSP/SYSTEM" "$home/.config/retroarch" "$home/.config/rpcs3" "$home/.local/share/shadPS4"
printf '[GameList]\nRecursivePaths = /old\n' > "$home/.config/PCSX2/inis/PCSX2.ini"
printf '[General]\nCurrentDirectory = /old\n' > "$home/.config/ppsspp/PSP/SYSTEM/ppsspp.ini"
printf 'video_driver = "wayland"\n' > "$home/.config/retroarch/retroarch.cfg"
printf '  Use recursive scan: false\n' > "$home/.config/rpcs3/config.yml"
cat > "$home/.local/share/shadPS4/config.json" <<JSON
{"General":{"keep":1,"install_dirs":[{"enabled":true,"path":"/other/ps4"},{"enabled":false,"path":"$home/ROMs/ps4"}]},"Other":{"ok":true}}
JSON

bash "$script" 2> "$tmp/warnings"

[ "$(crudini --get "$home/.config/PCSX2/inis/PCSX2.ini" GameList RecursivePaths)" = "$home/ROMs/ps2" ]
[ "$(crudini --get "$home/.config/ppsspp/PSP/SYSTEM/ppsspp.ini" General CurrentDirectory)" = "$home/ROMs/psp" ]
grep -Fxq "rgui_browser_directory = \"$home/ROMs\"" "$home/.config/retroarch/retroarch.cfg"
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPaths)" = "2" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath0)" = "$home/ROMs/gc" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath1)" = "$home/ROMs/wii" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General RecursiveISOPaths)" = "True" ]
grep -Fxq '  Use recursive scan: true' "$home/.config/rpcs3/config.yml"
[ "$(readlink "$home/.config/rpcs3/games/ps3")" = "$home/ROMs/ps3" ]
jq -e --arg p "$home/ROMs/ps4" '
  .General.keep == 1 and .Other.ok == true and
  (.General.install_dirs | length == 2) and
  (.General.install_dirs | any(.path == "/other/ps4")) and
  (.General.install_dirs | any(.path == $p and .enabled == true))
' "$home/.local/share/shadPS4/config.json" >/dev/null

# Dolphin: conserva las rutas extra y la activación es idempotente.
crudini --set "$home/.config/dolphin-emu/Dolphin.ini" General ISOPaths 4
crudini --set "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath2 "$home/custom/gc-extra"
crudini --set "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath3 "$home/custom/other"
bash "$script" 2> "$tmp/warnings-dolphin"
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPaths)" = "4" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath2)" = "$home/custom/gc-extra" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath3)" = "$home/custom/other" ]
bash "$script" 2> "$tmp/warnings-dolphin2"
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPaths)" = "4" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath2)" = "$home/custom/gc-extra" ]
[ "$(crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath3)" = "$home/custom/other" ]
if crudini --get "$home/.config/dolphin-emu/Dolphin.ini" General ISOPath4 >/dev/null 2>&1; then
  echo "FAIL: Dolphin ISOPaths extra no debe crecer" >&2
  exit 1
fi

# RPCS3: si games/ps3 es un directorio real, no se toca ni se anida el enlace.
rm "$home/.config/rpcs3/games/ps3"
mkdir -p "$home/.config/rpcs3/games/ps3"
printf 'keep\n' > "$home/.config/rpcs3/games/ps3/keep"
out=$(bash "$script" 2>&1)
[ "$(cat "$home/.config/rpcs3/games/ps3/keep")" = "keep" ]
[ ! -L "$home/.config/rpcs3/games/ps3/ps3" ] || {
  echo "FAIL: RPCS3 no debe crear games/ps3/ps3" >&2
  exit 1
}
grep -Fq 'no se modifica' <<< "$out"

# Configs inválidas: avisa, deja el archivo intacto y no falla.
printf '{"General":' > "$home/.local/share/shadPS4/config.json"
before=$(cat "$home/.local/share/shadPS4/config.json")
out=$(bash "$script" 2>&1)
[ "$(cat "$home/.local/share/shadPS4/config.json")" = "$before" ]
grep -Fq 'no se pudo actualizar' <<< "$out"

printf '[GameList\n' > "$home/.config/PCSX2/inis/PCSX2.ini"
before=$(cat "$home/.config/PCSX2/inis/PCSX2.ini")
out=$(bash "$script" 2>&1)
[ "$(cat "$home/.config/PCSX2/inis/PCSX2.ini")" = "$before" ]
grep -Fq 'no se pudo actualizar' <<< "$out"

echo "emulator rom paths test OK"
