#!/usr/bin/env bash
# Sync the flake to the Ally and rebuild there. Nix uses binary caches, so only
# paths missing from the caches are compiled on the Ally.
#
#   scripts/deploy-ally.sh [user@host]
#   SSH_KEY=/path/to/key scripts/deploy-ally.sh
#
# First deploy after enabling key-only SSH: the running system still accepts
# passwords, so install the key once with
#   ssh-copy-id -i ~/.ssh/ally_temp.pub lisandro@192.168.68.124
set -euo pipefail
host=${1:-lisandro@192.168.68.124}
flake=$(cd "$(dirname "$0")/.." && pwd)
key=${SSH_KEY:-$HOME/.ssh/ally_temp}
ssh_opts=(-o IdentitiesOnly=yes -i "$key")

ssh "${ssh_opts[@]}" "$host" 'mkdir -p ~/.nixos-conf'
# --delete removes files deleted locally; excluded .git/result are left alone.
rsync -a --delete --exclude=.git --exclude=result \
  -e "ssh -o IdentitiesOnly=yes -i $key" \
  "$flake/" "$host:~/.nixos-conf/"

ssh "${ssh_opts[@]}" -t "$host" "sudo nixos-rebuild switch --flake ~/.nixos-conf#ally"
