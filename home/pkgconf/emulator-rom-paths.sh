#!/usr/bin/env bash
# Actualiza rutas de ROMs en configs mutables de emuladores.
# No aborta la activación: cada error se avisa y deja el archivo original.
set -u

home="${HOME:?HOME no está definido}"
roms_dir="$home/ROMs"

warn() {
  printf 'emulator-rom-paths: %s\n' "$*" >&2
}

update_ini() {
  file=$1
  section=$2
  key=$3
  value=$4
  tmp=$(mktemp "${file}.XXXXXX") || {
    warn "no se pudo crear temporal para $file"
    return 0
  }
  if cp -p "$file" "$tmp" &&
    crudini --set "$tmp" "$section" "$key" "$value" &&
    mv -f "$tmp" "$file"; then
    return 0
  fi
  rm -f "$tmp"
  warn "no se pudo actualizar $file"
}

update_key_file() {
  file=$1
  key=$2
  replacement=$3
  tmp=$(mktemp "${file}.XXXXXX") || {
    warn "no se pudo crear temporal para $file"
    return 0
  }
  if KEY="$key" REPLACEMENT="$replacement" awk '
    BEGIN {
      key = ENVIRON["KEY"]
      replacement = ENVIRON["REPLACEMENT"]
      found = 0
    }
    $0 ~ ("^[[:space:]]*" key "[[:space:]]*=") {
      print replacement
      found = 1
      next
    }
    { print }
    END { if (!found) print replacement }
  ' "$file" > "$tmp" &&
    chmod --reference="$file" "$tmp" &&
    mv -f "$tmp" "$file"; then
    return 0
  fi
  rm -f "$tmp"
  warn "no se pudo actualizar $file"
}

update_rpcs3_recursive() {
  file=$1
  if ! grep -q '^[[:space:]]*Use recursive scan:' "$file"; then
    warn "no se encontró 'Use recursive scan' en $file; no se modifica"
    return 0
  fi
  tmp=$(mktemp "${file}.XXXXXX") || {
    warn "no se pudo crear temporal para $file"
    return 0
  }
  if awk '
    /^[[:space:]]*Use recursive scan:/ {
      sub(/Use recursive scan:.*/, "Use recursive scan: true")
      print
      next
    }
    { print }
  ' "$file" > "$tmp" &&
    chmod --reference="$file" "$tmp" &&
    mv -f "$tmp" "$file"; then
    return 0
  fi
  rm -f "$tmp"
  warn "no se pudo actualizar $file"
}

update_shadps4() {
  file=$1
  target=$2
  tmp=$(mktemp "${file}.XXXXXX") || {
    warn "no se pudo crear temporal para $file"
    return 0
  }
  if jq --arg p "$target" '
    .General = ((.General // {}) | if type == "object" then . else {} end)
    | .General.install_dirs = (
        ((.General.install_dirs // []) | if type == "array" then . else [] end)
        | map(select(type == "object" and .path != $p))
      ) + [{"enabled": true, "path": $p}]
  ' "$file" > "$tmp" &&
    chmod --reference="$file" "$tmp" &&
    mv -f "$tmp" "$file"; then
    return 0
  fi
  rm -f "$tmp"
  warn "no se pudo actualizar $file"
}

pcsx2_ini="$home/.config/PCSX2/inis/PCSX2.ini"
if [ -f "$pcsx2_ini" ]; then
  update_ini "$pcsx2_ini" GameList RecursivePaths "$roms_dir/ps2"
fi

ppsspp_ini="$home/.config/ppsspp/PSP/SYSTEM/ppsspp.ini"
if [ -f "$ppsspp_ini" ]; then
  update_ini "$ppsspp_ini" General CurrentDirectory "$roms_dir/psp"
fi

retroarch_cfg="$home/.config/retroarch/retroarch.cfg"
if [ -f "$retroarch_cfg" ]; then
  update_key_file "$retroarch_cfg" rgui_browser_directory "rgui_browser_directory = \"$roms_dir\""
fi

update_dolphin_paths() {
  file=$1
  old_count=$(crudini --get "$file" General ISOPaths 2>/dev/null || echo 0)
  case "$old_count" in
    '' | *[!0-9]*) old_count=0 ;;
  esac
  extras=()
  i=2
  while [ "$i" -lt "$old_count" ]; do
    path=$(crudini --get "$file" General "ISOPath$i" 2>/dev/null || true)
    if [ -n "$path" ] && [ "$path" != "$roms_dir/gc" ] && [ "$path" != "$roms_dir/wii" ]; then
      extras+=("$path")
    fi
    i=$((i + 1))
  done
  update_ini "$file" General ISOPath0 "$roms_dir/gc"
  update_ini "$file" General ISOPath1 "$roms_dir/wii"
  i=2
  if [ "${#extras[@]}" -gt 0 ]; then
    for path in "${extras[@]}"; do
      update_ini "$file" General "ISOPath$i" "$path"
      i=$((i + 1))
    done
  fi
  update_ini "$file" General ISOPaths "$i"
  update_ini "$file" General RecursiveISOPaths True
}

# Dolphin no crea el archivo hasta que se abre; se deja listo desde el principio.
dolphin_dir="$home/.config/dolphin-emu"
dolphin_ini="$dolphin_dir/Dolphin.ini"
if mkdir -p "$dolphin_dir" && {
  [ -f "$dolphin_ini" ] || : > "$dolphin_ini"
}; then
  update_dolphin_paths "$dolphin_ini"
else
  warn "no se pudo preparar $dolphin_ini"
fi

# RPCS3 no tiene opción de carpeta: escanea ~/.config/rpcs3/games.
rpcs3_games="$home/.config/rpcs3/games"
if ! mkdir -p "$rpcs3_games"; then
  warn "no se pudo preparar $rpcs3_games"
elif [ -e "$rpcs3_games/ps3" ] && [ ! -L "$rpcs3_games/ps3" ]; then
  warn "$rpcs3_games/ps3 existe y no es un enlace; no se modifica"
elif ! ln -sfn "$roms_dir/ps3" "$rpcs3_games/ps3"; then
  warn "no se pudo enlazar $rpcs3_games/ps3"
fi
rpcs3_cfg="$home/.config/rpcs3/config.yml"
if [ -f "$rpcs3_cfg" ]; then
  update_rpcs3_recursive "$rpcs3_cfg"
fi

shadps4_cfg="$home/.local/share/shadPS4/config.json"
if [ -f "$shadps4_cfg" ]; then
  update_shadps4 "$shadps4_cfg" "$roms_dir/ps4"
fi
