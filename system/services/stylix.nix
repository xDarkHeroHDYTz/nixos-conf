{
  pkgs,
  ...
}:

{
  stylix = {
    enable = true;
    autoEnable = true;
    polarity = "dark";

    opacity = {
      applications = 0.95;
      terminal = 0.90;
      popups = 1.0;
      desktop = 0.90;
    };

    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };

    # Evita recompilar gtksourceview (y sus dependientes) por cada tema
    targets.gtksourceview.enable = false;

    fonts = {
      sansSerif = {
        package = pkgs.inter;
        name = "Inter";
      };
      serif = {
        package = pkgs.inter;
        name = "Inter";
      };
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      sizes = {
        applications = 11;
        terminal = 12;
        desktop = 10;
      };
    };
  };
}
