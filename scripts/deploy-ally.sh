#!/usr/bin/env bash
# Builds the Ally's system here and installs it there, so the Ally never has to
# compile anything (it is usually on battery, and a build there takes ages).
#
#   scripts/deploy-ally.sh [user@host]
#
# Rebuilds on the Ally still ask for the sudo password; everything else runs
# from this machine.
set -euo pipefail
host=${1:-lisandro@192.168.68.124}
flake=$(cd "$(dirname "$0")/.." && pwd)

out=$(nix build --no-link --print-out-paths "$flake#nixosConfigurations.ally.config.system.build.toplevel")
nix copy --to "ssh://$host" "$out"

# Keep the sources in sync so the remote rebuild reuses the store paths above.
tar -C "$flake" -cf - --exclude=.git --exclude=result . |
  ssh "$host" 'mkdir -p ~/.nixos-conf && tar -C ~/.nixos-conf -xf -'

ssh -t "$host" "sudo nixos-rebuild switch --flake ~/.nixos-conf#ally"
