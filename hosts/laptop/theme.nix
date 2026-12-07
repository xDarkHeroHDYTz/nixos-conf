{
  pkgs,
  ...
}:

{
  stylix = {
    image = ../../wallpapers/wallhaven-o5zoy5.jpg;
    base16Scheme = "${pkgs.base16-schemes}/share/themes/nord.yaml";

    icons = {
      enable = true;
      dark = "Tela-nord-dark";
      light = "Tela-nord";
      package = pkgs.tela-icon-theme;
    };
  };
}
