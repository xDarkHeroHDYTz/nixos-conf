{
  lib,
  inputs,
  ...
}:

let
  username = lib.removeSuffix ".nix" (baseNameOf __curPos.file);
in
{
  imports = [
    # Configuracion del entorno de escritorio
    ./desktop.nix

    # Configuracion de programas
    # ../../home/pkgconf/cybersecurity.nix
    ../../home/pkgconf/desktop-apps.nix
    ../../home/pkgconf/emulators.nix
    ../../home/pkgconf/fastfetch.nix
    ../../home/pkgconf/git.nix
    ../../home/pkgconf/librewolf.nix
    ../../home/pkgconf/mangohud.nix
    ../../home/pkgconf/luciole.nix
    ../../home/pkgconf/neovim.nix
    ../../home/pkgconf/obs.nix
    ../../home/pkgconf/opencode.nix
    ../../home/pkgconf/openvr.nix
    ../../home/pkgconf/pengvin.nix
    ../../home/pkgconf/terminal.nix
    ../../home/pkgconf/phoenix-discord.nix
    ../../home/pkgconf/recuerdos-backup.nix
    ../../home/pkgconf/xdg.nix
    ../../home/pkgconf/nix-index.nix
    ../../home/pkgconf/zed-editor.nix

    # Secretos
    inputs.sops-nix.homeManagerModules.sops
    ../../home/secrets/secrets.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";
  };
}
