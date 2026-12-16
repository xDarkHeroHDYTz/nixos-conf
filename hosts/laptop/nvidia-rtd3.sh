#!/usr/bin/env bash
# Linux 7.3 ejecuta el sondeo de módulos en un kthread con root vacío y el
# driver NVIDIA no puede leer /sys/.../config; sin este re-sondeo, RTD3 queda
# deshabilitado (open-gpu-kernel-modules#1507).
#
# SYS_ROOT/PROC_ROOT permiten probar el script con árboles falsos. En el
# arranque real se usan /sys y /proc.
set -euo pipefail

SYS_ROOT="${NVIDIA_RTD3_SYS_ROOT:-/sys}"
PROC_ROOT="${NVIDIA_RTD3_PROC_ROOT:-/proc}"

# udev carga nvidia con libkmod, que ignora las reglas `install` de
# modprobe.d; por eso el re-sondeo va en un servicio.
udevadm settle --timeout=10 || true

if [ ! -d "$SYS_ROOT/module/nvidia" ]; then
  modprobe --ignore-install nvidia || exit 1
fi

for _ in {1..10}; do
  set -- "$PROC_ROOT"/driver/nvidia/gpus/*/power
  [ -e "$1" ] && break
  sleep 0.2
done

gpus=()
for p in "$PROC_ROOT"/driver/nvidia/gpus/*/power; do
  [ -e "$p" ] || continue
  grep -qE 'Runtime D3 status: *(Not supported|Disabled by default)' "$p" || continue
  bdf="${p#"$PROC_ROOT"/driver/nvidia/gpus/}"
  gpus+=("${bdf%/power}")
done
[ "${#gpus[@]}" -eq 0 ] && exit 0

# nvidia_uvm/modeset/drm mantienen referencias que impiden desvincular la GPU.
mods=()
for m in nvidia_drm nvidia_modeset nvidia_uvm; do
  [ -d "$SYS_ROOT/module/$m" ] && mods+=("$m")
done
if [ "${#mods[@]}" -gt 0 ]; then
  rmmod "${mods[@]}" || exit 1
fi

failed=0
rebind_failed=""
for bdf in "${gpus[@]}"; do
  if ! echo "$bdf" > "$SYS_ROOT/bus/pci/drivers/nvidia/unbind"; then
    failed=1
    break
  fi
  if ! echo "$bdf" > "$SYS_ROOT/bus/pci/drivers/nvidia/bind"; then
    rebind_failed="$bdf"
    break
  fi
done

if [ "${#mods[@]}" -gt 0 ]; then
  modprobe -a "${mods[@]}" || failed=1
fi

if [ -n "$rebind_failed" ]; then
  echo "$rebind_failed" > "$SYS_ROOT/bus/pci/drivers/nvidia/bind" 2>/dev/null || true
  echo "ERROR: no se pudo re-vincular la GPU $rebind_failed" >&2
  exit 1
fi
exit "$failed"
