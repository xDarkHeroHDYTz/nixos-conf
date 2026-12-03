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
    ./niri.nix
    ./noctalia.nix

    # Configuracion de programas
    # ../../home/pkgconf/cybersecurity.nix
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
      (pkgs.retroarch.withCores (
        cores: with cores; [
          beetle-psx-hw # PS1 con renderizado por hardware
          flycast # Dreamcast
          mupen64plus # N64 (mupen64plus-next)
          snes9x # SNES
          mgba # GBA
        ]
      ))
      pkgs.bitwarden-cli # `bw` para el plugin de Noctalia
      pkgs.wtype # autotype del plugin
    ];
  };
}
