# Apps por defecto que existen en las máquinas de escritorio (PC y laptop),
# pero no en la Ally. Viven acá para que xdg.nix solo tenga valores válidos en
# los tres hosts.
{ config, ... }:

let
  terminal = config.home.sessionVariables.TERMINAL;
in
{
  xdg = {
    desktopEntries = {
      nvim = {
        name = "Neovim";
        exec = "nvim";
        noDisplay = true;
      };
      nvim-terminal = {
        name = "Neovim (Terminal)";
        genericName = "Editor de Texto";
        exec = "${terminal} -e nvim %F";
        icon = "nvim";
        terminal = false;
        categories = [
          "Utility"
          "TextEditor"
        ];
        mimeType = [
          "text/plain"
          "application/x-shellscript"
        ];
      };
      bat-viewer = {
        name = "BAT Viewer (Terminal)";
        exec = "${terminal} -e bat --paging=always %F";
        icon = "text-editor";
        terminal = false;
        categories = [
          "Utility"
          "TextEditor"
        ];
        mimeType = [ "text/x-log" ];
      };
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
          "x-scheme-handler/magnet"
        ];
      };
    };

    mimeApps.defaultApplications = {
      # --- Texto, Código y Configuración (Neovim / Terminal) ---
      "text/plain" = [ "nvim-terminal.desktop" ];
      "application/x-shellscript" = [ "nvim-terminal.desktop" ];
      "application/x-yaml" = [ "nvim-terminal.desktop" ];
      "application/json" = [ "nvim-terminal.desktop" ];
      "application/xml" = [ "nvim-terminal.desktop" ];
      "text/css" = [ "nvim-terminal.desktop" ];
      # --- Visualización de Texto por Terminal (bat) ---
      "text/x-log" = [ "bat-viewer.desktop" ];
      # --- Imágenes ---
      "image/jpeg" = [ "imv-dir.desktop" ];
      "image/png" = [ "imv-dir.desktop" ];
      "image/webp" = [ "imv-dir.desktop" ];
      "image/gif" = [ "imv-dir.desktop" ];
      "image/heif" = [ "imv-dir.desktop" ];
      # --- Archivos Comprimidos ---
      "application/zip" = [ "org.gnome.FileRoller.desktop" ];
      "application/x-7z-compressed" = [ "org.gnome.FileRoller.desktop" ];
      "application/x-tar" = [ "org.gnome.FileRoller.desktop" ];
      "application/x-compressed-tar" = [ "org.gnome.FileRoller.desktop" ];
      # --- Productividad / Creatividad (solo PC y laptop) ---
      "text/markdown" = [ "obsidian.desktop" ];
      "text/x-nix" = [ "dev.zed.Zed.desktop" ];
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
      "application/x-bittorrent" = [ "aria2-torrent.desktop" ];
      "x-scheme-handler/magnet" = [ "aria2-torrent.desktop" ];
    };
  };
}
