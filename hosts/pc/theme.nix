{
  pkgs,
  ...
}:

{
  stylix = {
    image = ../../wallpapers/wallhaven-vqrgj8.jpg;
    base16Scheme = ./oscuro-intenso.yaml;

    icons = {
      enable = true;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
      package = pkgs.papirus-icon-theme;
    };
  };
}
