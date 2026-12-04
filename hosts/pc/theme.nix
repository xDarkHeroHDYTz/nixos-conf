{
  pkgs,
  ...
}:

{
  stylix = {
    image = ../../wallpapers/wallhaven-xlger3.jpg;
    base16Scheme = ./gruvbox-warm.yaml;
    # base16Scheme = "${pkgs.base16-schemes}/share/themes/everforest-dark-hard.yaml";

    icons = {
      enable = true;
      dark = "Gruvbox-Plus-Dark";
      light = "Gruvbox-Plus-Light";
      package = pkgs.gruvbox-plus-icons.override {
        folder-color = "firebrick";
      };
    };
  };
}
