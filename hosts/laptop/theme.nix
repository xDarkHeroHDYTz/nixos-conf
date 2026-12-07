{
  pkgs,
  ...
}:

{
  stylix = {
    image = ../../wallpapers/wallhaven-1q2zww.png;
    base16Scheme = ./frutiger-aero.yaml;

    icons = {
      enable = true;
      dark = "Tela-dark";
      light = "Tela-dark";
      package = pkgs.tela-icon-theme;
    };
  };
}
