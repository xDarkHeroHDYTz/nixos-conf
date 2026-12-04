{
  config,
  ...
}:

# Directorios del usuario y activación de mimeApps. Las asociaciones y entradas
# viven junto a la app que las usa (librewolf, vesktop, desktop-apps, hosts/ally).
{
  xdg = {
    enable = true;
    mimeApps.enable = true;

    userDirs = {
      enable = true;
      createDirectories = true;
      desktop = "${config.home.homeDirectory}/Escritorio";
      documents = "${config.home.homeDirectory}/Documentos";
      download = "${config.home.homeDirectory}/Descargas";
      music = "${config.home.homeDirectory}/Música";
      pictures = "${config.home.homeDirectory}/Imágenes";
      publicShare = "${config.home.homeDirectory}/Público";
      templates = "${config.home.homeDirectory}/Plantillas";
      videos = "${config.home.homeDirectory}/Videos";
    };
  };
}
