#!/usr/bin/env bash
# Prueba net_trust/net_untrust con nmcli, firewall-cmd y warp-cli falsos.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
host="${NETWORK_HOST:-laptop}"
if [ -z "${NETWORK_USER:-}" ]; then
  NETWORK_USER=$(nix eval --raw "$repo#nixosConfigurations.${host}.config.host.primaryUser" 2>/dev/null || echo "lisandro")
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mock="$tmp/bin"
mkdir -p "$mock" "$tmp/home"

for fn in _wifi_active_connection _wifi_reconnect net_trust net_untrust; do
  nix eval --raw "$repo#nixosConfigurations.${host}.config.home-manager.users.${NETWORK_USER}.programs.fish.functions.${fn}.body" > "$tmp/$fn.body"
done
{
  for fn in _wifi_active_connection _wifi_reconnect net_trust net_untrust; do
    printf 'function %s\n' "$fn"
    cat "$tmp/$fn.body"
    printf '\nend\n'
  done
} > "$tmp/functions.fish"

cat > "$mock/nmcli" <<'EOF'
#!/usr/bin/env bash
printf 'nmcli %s\n' "$*" >> "$CALLS"
if [ "${1:-}" = "-t" ]; then
  echo 'Casa:802-11-wireless'
  exit 0
fi
if [ "${1:-}" = "-g" ]; then
  case "${2:-}" in
    802-11-wireless.ssid) echo "Casa" ;;
    connection.zone) echo "nixos-fw-default" ;;
    802-11-wireless.cloned-mac-address) echo "permanent" ;;
  esac
  exit 0
fi
if [ "${FAIL_MODIFY:-0}" = "1" ] && [ "${2:-}" = "modify" ]; then
  exit 1
fi
EOF
cat > "$mock/firewall-cmd" <<'EOF'
#!/usr/bin/env bash
echo "nmcli-firewall $*" >> "$CALLS"
EOF
cat > "$mock/warp-cli" <<'EOF'
#!/usr/bin/env bash
printf 'warp-cli %s\n' "$*" >> "$CALLS"
EOF
chmod +x "$mock"/*

run_function() {
  fn="$1"
  : > "$tmp/calls"
  HOME="$tmp/home" PATH="$mock:$PATH" CALLS="$tmp/calls" FAIL_MODIFY="${FAIL_MODIFY:-0}" \
    fish --no-config -c "source '$tmp/functions.fish'; $fn" > "$tmp/out" 2>&1
}

# trust exitoso: cambia zona/MAC, reconecta y agrega el SSID a WARP.
run_function net_trust
grep -Fq 'ahora es SEGURA' "$tmp/out"
grep -Fq 'nmcli connection modify Casa connection.zone nixos-fw-default 802-11-wireless.cloned-mac-address permanent' "$tmp/calls"
if [ "$(grep -c 'nmcli connection modify' "$tmp/calls")" != "1" ]; then
  echo "FAIL: net_trust debe modificar ambos campos en una sola llamada" >&2
  exit 1
fi
grep -Fq 'nmcli connection down Casa' "$tmp/calls"
grep -Fq 'warp-cli trusted ssid add Casa' "$tmp/calls"

# Si modify falla, no debe reconectar ni decir que quedó segura.
if FAIL_MODIFY=1 run_function net_trust; then
  echo "FAIL: net_trust debe fallar si nmcli modify falla" >&2
  exit 1
fi
if grep -Fq 'ahora es SEGURA' "$tmp/out"; then
  echo "FAIL: no debe informar éxito si nmcli modify falla" >&2
  exit 1
fi
if grep -Fq 'nmcli connection down' "$tmp/calls"; then
  echo "FAIL: no debe reconectar si nmcli modify falla" >&2
  exit 1
fi

# untrust exitoso: limpia zona/MAC, reconecta y quita el SSID de WARP.
run_function net_untrust
grep -Fq 'ahora es INSEGURA' "$tmp/out"
grep -Fq 'nmcli connection modify Casa connection.zone  802-11-wireless.cloned-mac-address ' "$tmp/calls"
if [ "$(grep -c 'nmcli connection modify' "$tmp/calls")" != "1" ]; then
  echo "FAIL: net_untrust debe modificar ambos campos en una sola llamada" >&2
  exit 1
fi
grep -Fq 'warp-cli trusted ssid remove Casa' "$tmp/calls"

# Si modify falla en untrust, tampoco debe reconectar ni informar éxito.
if FAIL_MODIFY=1 run_function net_untrust; then
  echo "FAIL: net_untrust debe fallar si nmcli modify falla" >&2
  exit 1
fi
if grep -Fq 'ahora es INSEGURA' "$tmp/out"; then
  echo "FAIL: no debe informar éxito si nmcli modify falla" >&2
  exit 1
fi
if grep -Fq 'nmcli connection down' "$tmp/calls"; then
  echo "FAIL: no debe reconectar si nmcli modify falla" >&2
  exit 1
fi

echo "network fish functions test OK"
