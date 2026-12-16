#!/usr/bin/env bash
# Prueba el re-sondeo de NVIDIA sin tocar /sys ni /proc reales.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/hosts/laptop/nvidia-rtd3.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mock="$tmp/bin"
mkdir -p "$mock"

cat > "$mock/udevadm" <<'EOF'
#!/usr/bin/env bash
printf 'udevadm %s\n' "$*" >> "$CALLS"
EOF
cat > "$mock/modprobe" <<'EOF'
#!/usr/bin/env bash
printf 'modprobe %s\n' "$*" >> "$CALLS"
EOF
cat > "$mock/rmmod" <<'EOF'
#!/usr/bin/env bash
if [ "${FAIL_RMMOD:-0}" = "1" ]; then
  exit 1
fi
printf 'rmmod %s\n' "$*" >> "$CALLS"
EOF
chmod +x "$mock"/*

reset_case() {
  rm -rf "$tmp/sys" "$tmp/proc"
  mkdir -p "$tmp/sys/bus/pci/drivers/nvidia" "$tmp/sys/module"
  mkdir -p "$tmp/proc/driver/nvidia/gpus"
  : > "$tmp/calls"
}

run_script() {
  PATH="$mock:$PATH" CALLS="$tmp/calls" \
    NVIDIA_RTD3_SYS_ROOT="$tmp/sys" NVIDIA_RTD3_PROC_ROOT="$tmp/proc" \
    bash "$script"
}

# Sin GPU que necesite re-sondeo: no se toca ningún módulo.
reset_case
run_script
grep -Fq 'modprobe --ignore-install nvidia' "$tmp/calls"
if grep -Fq 'rmmod' "$tmp/calls"; then
  echo "FAIL: no debería descargar módulos sin GPU para re-sondear" >&2
  exit 1
fi

# GPU con RTD3 deshabilitado: descarga, desvincula, vincula y recarga.
reset_case
mkdir -p "$tmp/sys/module/nvidia" "$tmp/sys/module/nvidia_drm" "$tmp/sys/module/nvidia_modeset"
mkdir -p "$tmp/proc/driver/nvidia/gpus/0000:01:00.0"
printf 'Runtime D3 status: Disabled by default\n' > "$tmp/proc/driver/nvidia/gpus/0000:01:00.0/power"
run_script
grep -Fq 'rmmod nvidia_drm nvidia_modeset' "$tmp/calls"
[ "$(cat "$tmp/sys/bus/pci/drivers/nvidia/unbind")" = "0000:01:00.0" ]
[ "$(cat "$tmp/sys/bus/pci/drivers/nvidia/bind")" = "0000:01:00.0" ]
grep -Fq 'modprobe -a nvidia_drm nvidia_modeset' "$tmp/calls"

# RTD3 ya habilitado: no se toca nada.
reset_case
mkdir -p "$tmp/sys/module/nvidia"
mkdir -p "$tmp/proc/driver/nvidia/gpus/0000:01:00.0"
printf 'Runtime D3 status: Enabled\n' > "$tmp/proc/driver/nvidia/gpus/0000:01:00.0/power"
run_script
if grep -Fq 'rmmod' "$tmp/calls"; then
  echo "FAIL: RTD3 habilitado no debe descargar módulos" >&2
  exit 1
fi

# Si bind falla tras unbind, se recargan los módulos y el script falla.
reset_case
mkdir -p "$tmp/sys/module/nvidia" "$tmp/sys/module/nvidia_drm"
mkdir -p "$tmp/proc/driver/nvidia/gpus/0000:01:00.0"
printf 'Runtime D3 status: Disabled by default\n' > "$tmp/proc/driver/nvidia/gpus/0000:01:00.0/power"
ln -s /dev/full "$tmp/sys/bus/pci/drivers/nvidia/bind"
if run_script; then
  echo "FAIL: el script debe fallar si bind falla" >&2
  exit 1
fi
[ "$(cat "$tmp/sys/bus/pci/drivers/nvidia/unbind")" = "0000:01:00.0" ]
grep -Fq 'modprobe -a nvidia_drm' "$tmp/calls"

# Si rmmod falla, no se debe desvincular la GPU.
reset_case
mkdir -p "$tmp/sys/module/nvidia" "$tmp/sys/module/nvidia_drm"
mkdir -p "$tmp/proc/driver/nvidia/gpus/0000:01:00.0"
printf 'Runtime D3 status: Disabled by default\n' > "$tmp/proc/driver/nvidia/gpus/0000:01:00.0/power"
if FAIL_RMMOD=1 run_script; then
  echo "FAIL: el script debe fallar si rmmod falla" >&2
  exit 1
fi
[ ! -e "$tmp/sys/bus/pci/drivers/nvidia/unbind" ] || {
  echo "FAIL: no debe desvincular la GPU si rmmod falló" >&2
  exit 1
}

echo "nvidia-rtd3 test OK"
