{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  usuario = lib.removeSuffix ".nix" (baseNameOf __curPos.file);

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
    ../../home/pkgconf/mangohud.nix
    ../../home/pkgconf/git.nix
    ../../home/pkgconf/librewolf.nix
    ../../home/pkgconf/terminal.nix
    ../../home/pkgconf/vesktop.nix
    ../../home/pkgconf/xdg.nix
    ../../home/pkgconf/nix-index.nix
    ../../home/pkgconf/zed-editor.nix

    # Plasma Manager (declarative Plasma 6 config)
    inputs.plasma-manager.homeModules.plasma-manager

    # Secretos
    inputs.sops-nix.homeManagerModules.sops
    ../../home/secrets/secrets.nix
  ];

  home = {
    username = usuario;
    homeDirectory = "/home/${usuario}";
    stateVersion = "26.05";

    packages = with pkgs; [
      # --- GAMING ---
      faugus-launcher
      protonplus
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

    mimeApps.defaultApplications = {
      # Apps por defecto del Ally: solo GUI usable con ratón/táctil, sin depender
      # de Ctrl/Alt/Shift/Escape. Las de mpv, librewolf, vesktop y zed viven en
      # sus módulos; lo de PC/laptop en desktop-apps, neovim y nautilus.
      # --- Multimedia (mpv) ---
      "video/mp4" = [ "mpv.desktop" ];
      "video/x-matroska" = [ "mpv.desktop" ];
      "video/webm" = [ "mpv.desktop" ];
      "video/quicktime" = [ "mpv.desktop" ];
      "audio/mpeg" = [ "mpv.desktop" ];
      "audio/flac" = [ "mpv.desktop" ];
      "audio/wav" = [ "mpv.desktop" ];
      "audio/ogg" = [ "mpv.desktop" ];
      "audio/x-wav" = [ "mpv.desktop" ];
      # --- Edición de texto / código (Zed) ---
      "text/plain" = [ "dev.zed.Zed.desktop" ];
      "application/x-shellscript" = [ "dev.zed.Zed.desktop" ];
      "application/x-yaml" = [ "dev.zed.Zed.desktop" ];
      "application/json" = [ "dev.zed.Zed.desktop" ];
      "application/xml" = [ "dev.zed.Zed.desktop" ];
      "text/css" = [ "dev.zed.Zed.desktop" ];
      # --- Documentos ---
      "text/markdown" = [ "obsidian.desktop" ];
      "application/pdf" = [ "org.kde.okular.desktop" ];
      # --- Imágenes (Gwenview) ---
      "image/jpeg" = [ "org.kde.gwenview.desktop" ];
      "image/png" = [ "org.kde.gwenview.desktop" ];
      "image/webp" = [ "org.kde.gwenview.desktop" ];
      "image/gif" = [ "org.kde.gwenview.desktop" ];
      "image/heif" = [ "org.kde.gwenview.desktop" ];
      # --- Archivos comprimidos (Ark) ---
      "application/zip" = [ "org.kde.ark.desktop" ];
      "application/x-7z-compressed" = [ "org.kde.ark.desktop" ];
      "application/x-tar" = [ "org.kde.ark.desktop" ];
      "application/x-compressed-tar" = [ "org.kde.ark.desktop" ];
    };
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
    zed-editor.enable = true;
  };
}
