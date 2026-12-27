{
  pkgs,
  lib,
  inputs,
  ...
}:

let
  username = lib.removeSuffix ".nix" (baseNameOf __curPos.file);

  # Definición única del lanzador "Return to Gaming Mode", instalado en el menú
  # de aplicaciones y en el escritorio de Plasma. Debe ser ejecutable: KDE no
  # lanza .desktop no confiables desde el escritorio.
  returnToGaming = pkgs.writeTextFile {
    name = "return-to-gaming-mode.desktop";
    executable = true;
    text = ''
      [Desktop Entry]
      Type=Application
      Name=Return to Gaming Mode
      Comment=Cerrar la sesión de escritorio y volver a Steam Gaming Mode
      Exec=steamos-session-select gaming
      Icon=steam
      Terminal=false
      Categories=System;
    '';
  };
in
{
  imports = [
    # Configuraciones de programas
    ../../home/pkgconf/emulators.nix
    ../../home/pkgconf/git.nix
    ../../home/pkgconf/librewolf.nix
    ../../home/pkgconf/mangohud.nix
    ../../home/pkgconf/nix-index.nix
    ../../home/pkgconf/terminal.nix
    ../../home/pkgconf/phoenix-discord.nix
    ../../home/pkgconf/xdg.nix
    ../../home/pkgconf/zed-editor.nix

    # Secretos
    inputs.sops-nix.homeManagerModules.sops
    ../../home/secrets/secrets.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";

    packages = with pkgs; [
      # --- GAMING ---
      faugus-launcher
      protontricks
      r2modman

      # --- TERMINAL Y CLI ---
      btop
      bitwarden-cli
      fetch
      p7zip
      wtype

      # --- MULTIMEDIA ---
      mpv
    ];

    # Icono en el escritorio de Plasma (Folder View) para volver a Gaming Mode.
    file."Escritorio/return-to-gaming-mode.desktop".source = returnToGaming;
  };

  xdg = {
    dataFile."applications/return-to-gaming-mode.desktop".source = returnToGaming; # Misma entrada en el menú de aplicaciones.
  };

  programs = {
    fish.shellAliases = {
      gaming-mode = "steamos-session-select gaming";
      desktop-mode = "steamos-session-select desktop";
    };
    mpv.enable = true;
    obsidian.enable = true;
    aria2.enable = true;
    gh.enable = true;
    yt-dlp.enable = true;
    obs-studio.enable = true;
  };
}
