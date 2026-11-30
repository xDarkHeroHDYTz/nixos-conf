# Default apps that exist on the desktop machines (PC and laptop), but not on
# the Ally. Kept here so xdg.nix only holds values valid on all three hosts.
{ config, ... }:
{
  xdg = {
    desktopEntries = {
      aria2-torrent = {
        name = "Aria2 Downloader (Terminal)";
        genericName = "Gestor de Descargas Torrent";
        exec = "ghostty -e aria2c -d ${config.xdg.userDirs.download} %F";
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
