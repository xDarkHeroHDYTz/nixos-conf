{
  config,
  pkgs,
  ...
}:

let
  toml = pkgs.formats.toml { };
  c = config.lib.stylix.colors.withHashtag;
in
{
  home.sessionVariables.FILE_MANAGER = "luciole";

  # Explorador de archivos Luciole y apertura de archivos comprimidos.
  home.packages = with pkgs; [
    luciole
    file-roller
    wsdd
  ];

  # Preferencias migradas de settings.toml; Luciole solo escribe overrides ahí.
  xdg.configFile."luciole/config.toml".source = toml.generate "luciole-config.toml" {
    schema_version = 1;
    browser = {
      color_scheme = "auto";
      view_mode = "grid";
      show_permanent_deletion = true;
      remember_recent = true;
      background_opacity = config.stylix.opacity.applications;
      # Terminal declarado en terminal.nix; Luciole agrega --working-directory y
      # desactiva la instancia única para que la activación no ignore la ruta.
      terminal_command = config.home.sessionVariables.TERMINAL;

      # Un clic en la barra de ruta edita la ruta completa; carpetas primero,
      # visibles antes que ocultos.
      single_click_location_edit = true;
      directories_first = true;
      hidden_last = true;
      show_hidden = true;
    };
  };

  # Paleta de Luciole desde Stylix. "auto" usa la tabla [colors].
  xdg.configFile."luciole/colors.toml".source = toml.generate "luciole-colors.toml" {
    colors = {
      primary = c.base0D;
      on_primary = c.base00;
      primary_container = "${c.base0D}33";
      on_primary_container = c.base05;
      secondary = c.base0E;
      on_secondary = c.base00;
      secondary_container = "${c.base0E}33";
      on_secondary_container = c.base05;
      tertiary = c.base0C;
      on_tertiary = c.base00;
      tertiary_container = "${c.base0C}33";
      on_tertiary_container = c.base05;
      error = c.base08;
      on_error = c.base00;
      error_container = "${c.base08}33";
      on_error_container = c.base05;
      surface = c.base00;
      surface_container_low = c.base01;
      surface_container = c.base01;
      surface_container_high = c.base02;
      surface_container_highest = c.base03;
      on_surface = c.base05;
      on_surface_variant = c.base04;
      outline_variant = c.base03;
      hover = c.base02;
      on_hover = c.base05;
      shadow = "#000000";
      scrim = "#000000";
    };
  };

  xdg.mimeApps.defaultApplications = {
    "application/zip" = [ "org.gnome.FileRoller.desktop" ];
    "application/x-7z-compressed" = [ "org.gnome.FileRoller.desktop" ];
    "application/x-tar" = [ "org.gnome.FileRoller.desktop" ];
    "application/x-compressed-tar" = [ "org.gnome.FileRoller.desktop" ];
  };
}
