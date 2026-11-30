#!/usr/bin/env bash
# Sync the flake to the Ally and rebuild there. Nix uses binary caches, so only
# paths missing from the caches are compiled on the Ally.
#
#   scripts/deploy-ally.sh [user@host]
set -euo pipefail
host=${1:-lisandro@192.168.68.124}
flake=$(cd "$(dirname "$0")/.." && pwd)

tar -C "$flake" -cf - --exclude=.git --exclude=result . |
  ssh "$host" 'mkdir -p ~/.nixos-conf && tar -C ~/.nixos-conf -xf -'

ssh -t "$host" "sudo nixos-rebuild switch --flake ~/.nixos-conf#ally"
