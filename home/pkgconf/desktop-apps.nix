{
  config,
  lib,
  pkgs,
  ...
}:

# Paquetes y programas comunes a pc y laptop.
let
  terminal = config.home.sessionVariables.TERMINAL;
in
{
  home.packages = with pkgs; [
    # --- DESARROLLO Y LENGUAJES ---
    nil
    nixd

    # --- GAMING ---
    faugus-launcher
    hydralauncher
    prismlauncher
    protonplus
    protontricks
    r2modman

    # --- MULTIMEDIA (AUDIO, VIDEO, IMAGEN Y EDICIÓN) ---
    audacity
    blender
    cadcraft
    cliamp
    designcraft
    effectcraft
    exiftool
    ffmpeg
    filmcraft
    lightcraft
    photocraft
    rembg
    soundcraft
    vectorcraft

    # --- PRODUCTIVIDAD, GESTIÓN Y UTILIDADES ---
    gnome-calculator
    gnome-disk-utility
    libreoffice

    # --- TERMINAL Y PRODUCTIVIDAD CLI ---
    bitwarden-cli
    cmatrix
    fetch
    p7zip
    tty-clock
    wiremix
    wtype

    # --- OVERRIDES ---
    # nixpkgs ya envuelve el binario; sumar los flags a ese wrapper evita el doble wrap.
    # shortcut: se apoya en el texto de installPhase; si nixpkgs lo cambia, el assert corta la evaluación.
    (roomeqwizard.overrideAttrs (
      oldAttrs:
      let
        needle = "makeWrapper $out/share/roomeqwizard/roomeqwizard $out/bin/roomeqwizard \\";
        replacement = "makeWrapper $out/share/roomeqwizard/roomeqwizard $out/bin/roomeqwizard --set _JAVA_AWT_WM_NONREPARENTING 1 --add-flags \"-Dsun.uiScale=1.0\" --add-flags \"-Dsun.java2d.opengl=false\" \\";
      in
      {
        installPhase =
          assert lib.hasInfix needle oldAttrs.installPhase;
          builtins.replaceStrings [ needle ] [ replacement ] oldAttrs.installPhase;
      }
    ))
  ];

  programs = {
    btop.enable = true;
    mpv.enable = true;
    obsidian.enable = true;
    zathura.enable = true;
    aria2.enable = true;
    gh.enable = true;
    imv.enable = true;
    yt-dlp.enable = true;
  };

  xdg = {
    desktopEntries = {
      cliamp = {
        name = "Cliamp";
        genericName = "Reproductor de Música";
        exec = "${terminal} -e cliamp ${config.xdg.userDirs.music}";
        icon = "multimedia-audio-player";
        terminal = false;
        categories = [
          "AudioVideo"
          "Audio"
          "Player"
        ];
        mimeType = [
          "audio/mpeg"
          "audio/flac"
          "audio/wav"
          "audio/ogg"
        ];
      };
      wiremix = {
        name = "Wiremix";
        genericName = "Control de Volumen";
        exec = "${terminal} -e wiremix";
        icon = "multimedia-volume-control";
        terminal = false;
        categories = [
          "AudioVideo"
          "Audio"
          "Mixer"
        ];
      };
      aria2-torrent = {
        name = "Aria2 Downloader (Terminal)";
        genericName = "Gestor de Descargas Torrent";
        exec = "${terminal} -e aria2c -d ${config.xdg.userDirs.download} %F";
        icon = "network-workgroup";
        terminal = false;
        categories = [
          "Network"
          "FileTransfer"
        ];
        mimeType = [
          "application/x-bittorrent"
        ];
      };
      aria2-url = {
        name = "Aria2 Downloader (Enlace)";
        genericName = "Gestor de Descargas";
        exec = "${terminal} -e aria2c -d ${config.xdg.userDirs.download} %U";
        icon = "network-workgroup";
        terminal = false;
        categories = [
          "Network"
          "FileTransfer"
        ];
        mimeType = [
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "application/octet-stream"
          "x-scheme-handler/magnet"
        ];
      };
    };

    mimeApps.defaultApplications = {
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
      # --- BitTorrent y descargas (aria2) ---
      "application/x-bittorrent" = [ "aria2-torrent.desktop" ];
      "x-scheme-handler/magnet" = [ "aria2-url.desktop" ];
      # --- Imágenes (imv) ---
      "image/jpeg" = [ "imv-dir.desktop" ];
      "image/png" = [ "imv-dir.desktop" ];
      "image/webp" = [ "imv-dir.desktop" ];
      "image/gif" = [ "imv-dir.desktop" ];
      "image/heif" = [ "imv-dir.desktop" ];
      # --- Documentos ---
      "text/markdown" = [ "obsidian.desktop" ];
      "application/pdf" = [ "org.pwmt.zathura.desktop" ];
      "application/epub+zip" = [ "libreoffice-writer.desktop" ];
      "application/vnd.oasis.opendocument.text" = [ "libreoffice-writer.desktop" ];
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = [
        "libreoffice-writer.desktop"
      ];
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = [
        "libreoffice-calc.desktop"
      ];
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" = [
        "libreoffice-impress.desktop"
      ];
      # --- Creatividad ---
      "application/x-kdenlive" = [ "ai.storyteller.filmcraft.desktop" ];
      "audio/x-aup" = [ "audacity.desktop" ];
      "image/svg+xml" = [ "ai.storyteller.vectorcraft.desktop" ];
      "image/x-xcf" = [ "ai.storyteller.photocraft.desktop" ];
      "image/x-canon-cr2" = [ "ai.storyteller.lightcraft.desktop" ];
      "image/x-canon-cr3" = [ "ai.storyteller.lightcraft.desktop" ];
      "image/x-nikon-nef" = [ "ai.storyteller.lightcraft.desktop" ];
      "image/x-sony-arw" = [ "ai.storyteller.lightcraft.desktop" ];
      "image/x-adobe-dng" = [ "ai.storyteller.lightcraft.desktop" ];
      "image/tiff" = [ "ai.storyteller.lightcraft.desktop" ];
    };

    # Solo como opción en "Abrir con"; librewolf sigue siendo el predeterminado para http/https.
    mimeApps.associations.added = {
      "x-scheme-handler/http" = [ "aria2-url.desktop" ];
      "x-scheme-handler/https" = [ "aria2-url.desktop" ];
    };
  };
}
