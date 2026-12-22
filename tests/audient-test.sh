#!/usr/bin/env bash
# Prueba audient.sh con un árbol sysfs falso, sin tocar /sys ni /run.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/system/hardware/audient.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mock="$tmp/bin"
mkdir -p "$mock"
cat > "$mock/logger" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$mock/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$mock"/*

reset_case() {
  rm -rf "$tmp/sys" "$tmp/marker" "$tmp/out"
  mkdir -p "$tmp/sys/bus/usb/devices/1-2/power" "$tmp/sys/bus/usb/drivers/usb"
  printf '2708\n' > "$tmp/sys/bus/usb/devices/1-2/idVendor"
  printf 'auto\n' > "$tmp/sys/bus/usb/devices/1-2/power/control"
  : > "$tmp/sys/bus/usb/drivers/usb/unbind"
  : > "$tmp/sys/bus/usb/drivers/usb/bind"
}

run_script() {
  AUDIENT_SYS_ROOT="$tmp/sys" AUDIENT_MARKER_FILE="$tmp/marker" \
    PATH="$mock:$PATH" bash "$script" "$1" > "$tmp/out" 2>&1
}

# Unbind falla: debe devolver error y no crear el marcador.
reset_case
rm "$tmp/sys/bus/usb/drivers/usb/unbind"
mkdir "$tmp/sys/bus/usb/drivers/usb/unbind"
if run_script pre; then
  echo "FAIL: pre debe fallar si unbind falla" >&2
  exit 1
fi
[ ! -e "$tmp/marker" ]
if grep -Fq 'successfully isolated' "$tmp/out"; then
  echo "FAIL: no debe informar éxito si unbind falla" >&2
  exit 1
fi

# Marcador no creable: debe fallar antes de desvincular el dispositivo.
reset_case
if AUDIENT_SYS_ROOT="$tmp/sys" AUDIENT_MARKER_FILE="$tmp/no-such-dir/marker" \
  PATH="$mock:$PATH" bash "$script" pre > "$tmp/out" 2>&1; then
  echo "FAIL: pre debe fallar si no puede crear el marcador" >&2
  exit 1
fi
[ ! -s "$tmp/sys/bus/usb/drivers/usb/unbind" ] || {
  echo "FAIL: pre no debe desvincular si no puede crear el marcador" >&2
  exit 1
}
grep -Fq 'could not create marker' "$tmp/out"

# Camino normal: pre desvincula y post acepta el dispositivo ya enlazado.
reset_case
run_script pre
[ -f "$tmp/marker" ]
[ "$(cat "$tmp/sys/bus/usb/drivers/usb/unbind")" = "1-2" ]
[ "$(cat "$tmp/sys/bus/usb/devices/1-2/power/control")" = "on" ]
ln -s /dev/null "$tmp/sys/bus/usb/devices/1-2/driver"
run_script post
[ ! -e "$tmp/marker" ]
grep -Fq 'successfully resumed' "$tmp/out"

# Bind falla: no debe informar éxito.
reset_case
run_script pre
rm "$tmp/sys/bus/usb/drivers/usb/bind"
ln -s /dev/full "$tmp/sys/bus/usb/drivers/usb/bind"
if run_script post; then
  echo "FAIL: post debe fallar si bind falla" >&2
  exit 1
fi
if grep -Fq 'successfully resumed' "$tmp/out"; then
  echo "FAIL: no debe informar éxito si bind falla" >&2
  exit 1
fi

# Bind escribe, pero el enlace del driver no aparece: debe fallar la verificación.
reset_case
run_script pre
if run_script post; then
  echo "FAIL: post debe fallar si el driver no queda enlazado" >&2
  exit 1
fi
grep -Fq 'not bound after bind attempt' "$tmp/out"

echo "audient test OK"
