{
  pkgs,
  ...
}:

{
  stylix = {
    image = ../../assets/pc-background.jpg;
    base16Scheme = ./oled-warm.yaml;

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
