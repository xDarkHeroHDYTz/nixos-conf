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
      dark = "Gruvbox-Plus-Dark";
      light = "Gruvbox-Plus-Light";
      package = pkgs.gruvbox-plus-icons.override {
        folder-color = "red";
      };
    };
  };
}
