{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  usuario = lib.removeSuffix ".nix" (baseNameOf __curPos.file);
in
{
  imports = [
    # Configuracion del entorno de escritorio
    inputs.niri.homeModules.niri
    ../../home/niri/settings-laptop.nix
    ../../home/pkgconf/noctalia.nix

    # Configuracion de programas
    ../../home/pkgconf/cybersecurity.nix
    ../../home/pkgconf/desktop-apps.nix
    ../../home/pkgconf/git.nix
    ../../home/pkgconf/librewolf.nix
    ../../home/pkgconf/mangohud.nix
    ../../home/pkgconf/nautilus.nix
    ../../home/pkgconf/neovim.nix
    ../../home/pkgconf/opencode.nix
    ../../home/pkgconf/terminal.nix
    ../../home/pkgconf/vesktop.nix
    ../../home/pkgconf/xdg.nix
    ../../home/pkgconf/desktop-defaults.nix
    ../../home/pkgconf/zed-editor.nix

    # Secretos
    inputs.sops-nix.homeManagerModules.sops
    ../../home/secrets/secrets.nix
  ];

  home = {
    username = usuario;
    homeDirectory = "/home/${usuario}";
    stateVersion = "26.05";

    packages = [
      # Solo el core de PS1 distingue a este host del pc: el liviano, por batería.
      (pkgs.retroarch.withCores (
        cores: with cores; [
          pcsx-rearmed # PS1 liviano (útil en la laptop)
          flycast # Dreamcast
          mupen64plus # N64 (mupen64plus-next)
          snes9x # SNES
          mgba # GBA
        ]
      ))
    ];
  };
}
