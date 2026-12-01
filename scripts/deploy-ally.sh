#!/usr/bin/env bash
# Sincroniza el flake a la Ally y reconstruye allá. Nix usa cachés binarias, así
# que solo se compilan en la Ally las rutas que faltan en las cachés.
#
#   scripts/deploy-ally.sh [user@host]
#   SSH_KEY=/path/to/key scripts/deploy-ally.sh
#
# Primer deploy después de habilitar SSH solo con clave: el sistema en ejecución
# todavía acepta contraseñas, así que instalá la clave una vez con
#   ssh-copy-id -i ~/.ssh/ally_temp.pub lisandro@192.168.68.124
set -euo pipefail
host=${1:-lisandro@192.168.68.124}
flake=$(cd "$(dirname "$0")/.." && pwd)
key=${SSH_KEY:-$HOME/.ssh/ally_temp}
ssh_opts=(-o IdentitiesOnly=yes -i "$key")

ssh "${ssh_opts[@]}" "$host" 'mkdir -p ~/.nixos-conf'
# --delete borra archivos eliminados localmente; .git y result quedan excluidos.
rsync -a --delete --exclude=.git --exclude=result \
  -e "ssh -o IdentitiesOnly=yes -i $key" \
  "$flake/" "$host:~/.nixos-conf/"

ssh "${ssh_opts[@]}" -t "$host" "sudo nixos-rebuild switch --flake ~/.nixos-conf#ally"
