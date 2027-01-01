{ pkgs, ... }:

let
  backup = pkgs.writeShellScriptBin "recuerdos-backup" ''
    set -euo pipefail

    if [ "$#" -ne 1 ] || [[ "$1" != "hdd" && "$1" != "ssd" ]]; then
      echo "uso: recuerdos-backup hdd|ssd" >&2
      exit 2
    fi

    mnt="/run/media/lisandro/BACKUP_''${1^^}"
    src="/home/lisandro/Imágenes/Recuerdos ordenados"
    dst="$mnt/Recuerdos"

    if ! mountpoint -q "$mnt"; then
      echo "ERROR: $mnt no está montado. Conectá el disco y montalo desde el gestor de archivos (o udisksctl mount -b /dev/sdX1)." >&2
      exit 1
    fi
    if [ ! -d "$src" ]; then
      echo "ERROR: no existe $src" >&2
      exit 1
    fi
    if [ ! -d "$dst" ]; then
      mkdir -p "$dst" || {
        echo "ERROR: no puedo crear $dst. Revisá permisos de $mnt" >&2
        exit 1
      }
    fi
    if [ ! -w "$dst" ]; then
      echo "ERROR: sin permiso de escritura en $dst. Revisá permisos de $mnt" >&2
      exit 1
    fi

    state="''${XDG_STATE_HOME:-$HOME/.local/state}"
    mkdir -p "$state"
    fecha=$(date +%F)
    log="$state/recuerdos-$1-$fecha.log"

    # Chequeo rápido por tamaño+mtime (sin --checksum): en discos USB lentos es
    # lo único viable. Solo lee lo nuevo o modificado.
    ${pkgs.rsync}/bin/rsync -ah --itemize-changes --delete \
      --backup --backup-dir="$dst/.deleted-$fecha" \
      "$src/" "$dst/" 2>&1 | tee "$log"

    # Retención de copias de archivos borrados/modificados.
    ${pkgs.findutils}/bin/find "$dst" -mindepth 1 -maxdepth 1 -type d \
      -name '.deleted-*' -mtime +90 -exec rm -rf -- {} +

    echo "Listo: $1 ($log)"
  '';

  verify = pkgs.writeShellScriptBin "recuerdos-verificar" ''
    set -euo pipefail

    if [ "$#" -ne 1 ] || [[ "$1" != "hdd" && "$1" != "ssd" ]]; then
      echo "uso: recuerdos-verificar hdd|ssd" >&2
      exit 2
    fi

    mnt="/run/media/lisandro/BACKUP_''${1^^}"
    src="/home/lisandro/Imágenes/Recuerdos ordenados"
    dst="$mnt/Recuerdos"

    if ! mountpoint -q "$mnt"; then
      echo "ERROR: $mnt no está montado. Conectá el disco y montalo desde el gestor de archivos (o udisksctl mount -b /dev/sdX1)." >&2
      exit 1
    fi
    if [ ! -d "$dst" ]; then
      echo "ERROR: no existe $dst" >&2
      exit 1
    fi

    state="''${XDG_STATE_HOME:-$HOME/.local/state}"
    mkdir -p "$state"
    manifest="$state/recuerdos-$1.sha256"

    # El manifiesto se genera desde el origen (NVMe, rápido) y se verifica
    # contra el disco lento. Lectura secuencial de ambos: lento pero es auditoría.
    (
      cd "$src"
      ${pkgs.findutils}/bin/find . -type f -print0 \
        | ${pkgs.coreutils}/bin/sort -z \
        | ${pkgs.findutils}/bin/xargs -0 ${pkgs.coreutils}/bin/sha256sum
    ) > "$manifest"

    ( cd "$dst" && ${pkgs.coreutils}/bin/sha256sum -c "$manifest" --quiet )
    echo "$1 OK ($manifest)"
  '';
in
{
  home.packages = [
    backup
    verify
  ];
}
