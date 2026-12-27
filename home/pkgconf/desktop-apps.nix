{
  config,
  lib,
  pkgs,
  ...
}:

# Paquetes y programas comunes a pc y laptop.
let
  terminal = config.home.sessionVariables.TERMINAL;
  aria2Handler = pkgs.writeShellScript "aria2-download-handler" ''
    set -euo pipefail
    downloadDir=${lib.escapeShellArg config.xdg.userDirs.download}
    args=()
    for arg in "$@"; do
      case "''${arg,,}" in
        magnet:*)
          args+=("$arg")
          ;;
        file://*)
          path="''${arg#file://}"
          printf -v path '%b' "''${path//%/\\x}"
          args+=("$path")
          ;;
        *.torrent)
          args+=("$arg")
          ;;
        *)
          args+=("$arg")
          ;;
      esac
    done
    exec ${lib.getExe pkgs.aria2} -d "$downloadDir" "''${args[@]}"
  '';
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
      aria2 = {
        name = "Aria2 Downloader (Terminal)";
        genericName = "Gestor de Descargas";
        exec = "${terminal} -e ${aria2Handler} %U";
        icon = "network-workgroup";
        terminal = false;
        categories = [
          "Network"
          "FileTransfer"
        ];
        mimeType = [
          "application/x-bittorrent"
          "x-scheme-handler/magnet"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "application/octet-stream"
        ];
      };
    };
  };
}
