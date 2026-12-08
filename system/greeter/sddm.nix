{
  pkgs,
  lib,
  config,
  ...
}:

let
  # Colores de Stylix con prefijo #
  colors = config.lib.stylix.colors.withHashtag;

  # Fuentes de Stylix
  fontName = config.stylix.fonts.sansSerif.name;
  fontSize = "12";

  # Tema astronaut personalizado con colores de Stylix
  sddmAstronaut = pkgs.sddm-astronaut.override {
    themeConfig = {
      # Fuente
      Font = fontName;
      FontSize = fontSize;

      # Esquinas redondeadas
      RoundCorners = "16";

      # Fondo - usa el wallpaper de Stylix
      BackgroundPlaceholder = "${config.stylix.image}";
      Background = "${config.stylix.image}";
      BackgroundSpeed = "1.0";
      PauseBackground = "";
      CropBackground = "false";
      BackgroundHorizontalAlignment = "center";
      BackgroundVerticalAlignment = "center";
      DimBackground = "0.15";

      # Colores del header (fecha/hora)
      HeaderTextColor = colors.base05;
      DateTextColor = colors.base04;
      TimeTextColor = colors.base05;

      # Colores del formulario
      FormBackgroundColor = "${colors.base00}cc";
      BackgroundColor = "${colors.base00}cc";
      DimBackgroundColor = "${colors.base00}cc";

      LoginFieldBackgroundColor = "${colors.base01}bb";
      PasswordFieldBackgroundColor = "${colors.base01}bb";
      LoginFieldTextColor = colors.base05;
      PasswordFieldTextColor = colors.base05;
      UserIconColor = colors.base0D;
      PasswordIconColor = colors.base0D;

      PlaceholderTextColor = colors.base03;
      WarningColor = colors.base08;

      # Botón de login
      LoginButtonTextColor = colors.base00;
      LoginButtonBackgroundColor = colors.base0D;
      LoginButtonHoverBackgroundColor = colors.base0E;
      LoginButtonPressedBackgroundColor = colors.base0E;

      # Botones de sistema (apagar, reiniciar, etc.)
      SystemButtonsIconsColor = colors.base05;
      SystemButtonsHoverIconsColor = colors.base0D;

      # Selector de sesión
      SessionButtonTextColor = colors.base05;
      SessionButtonHoverTextColor = colors.base0D;
      SessionButtonSelectedTextColor = colors.base0D;
      SessionButtonSelectedBackgroundColor = "${colors.base01}bb";

      # Teclado virtual
      VirtualKeyboardButtonTextColor = colors.base05;
      VirtualKeyboardButtonHoverTextColor = colors.base0D;

      # Dropdowns
      DropdownTextColor = colors.base05;
      DropdownSelectedBackgroundColor = "${colors.base01}bb";
      DropdownBackgroundColor = "${colors.base00}cc";
      DropdownBorderColor = colors.base02;

      # Highlight/Selección (afecta menús contextuales, dropdowns, items seleccionados)
      HighlightTextColor = colors.base00;
      HighlightBackgroundColor = colors.base0D;
      HighlightBorderColor = colors.base0D;

      # Hover states
      HoverUserIconColor = colors.base0E;
      HoverPasswordIconColor = colors.base0E;
      HoverSystemButtonsIconsColor = colors.base0E;
      HoverSessionButtonTextColor = colors.base0E;
      HoverVirtualKeyboardButtonTextColor = colors.base0E;

      # Blur - menos intenso, más natural
      PartialBlur = "true";
      BlurMax = "20";
      Blur = "1.5";

      # Posición del formulario
      HaveFormBackground = "true";
      FormPosition = "center";

      # Cursor
      CursorTheme = config.stylix.cursor.name;
      CursorSize = toString config.stylix.cursor.size;

      # Usar username en vez del nombre completo
      UseRealName = "false";

      # Tema integrado (opcional: hyprland_kath, kitty, etc.)
      # embeddedTheme = "hyprland_kath";
    };
  };
in
{
  # Configura SDDM
  services.displayManager.sddm = {
    enable = true;
    package = lib.mkDefault pkgs.kdePackages.sddm;
    theme = "sddm-astronaut-theme";
    extraPackages = with pkgs; [
      kdePackages.qtsvg
      kdePackages.qtvirtualkeyboard
      kdePackages.qtmultimedia
      sddmAstronaut
    ];

    # Configuración adicional
    settings = {
      General = {
        InputMethod = "qtvirtualkeyboard";
        Numlock = "on";
      };
      Theme = {
        # El cursor ya se configura via themeConfig arriba, pero esto sirve para el tema Breeze fallback
        CursorTheme = config.stylix.cursor.name;
        CursorSize = toString config.stylix.cursor.size;
      };
      Wayland = {
        EnableHiDPI = true;
      };
    };

    # Habilita Wayland para SDDM (necesario para Niri/Plasma en Wayland)
    # El compositor se detecta automáticamente; "kwin" para Plasma, "weston" genérico
    wayland = {
      enable = true;
      compositor = "weston";
    };
  };

  # Asegura que el tema esté en systemPackages también
  environment.systemPackages = [
    sddmAstronaut
    config.stylix.cursor.package
  ];

  # Configura el cursor para SDDM (usuario sddm)
  users.users.sddm = {
    extraGroups = [ "video" ];
  };

  # Configura el tema de cursor globalmente via variables de entorno
  # para que SDDM (usuario sddm) lo encuentre
  environment.variables = {
    XCURSOR_THEME = config.stylix.cursor.name;
    XCURSOR_SIZE = toString config.stylix.cursor.size;
    # Asegura que el tema esté en XDG_DATA_DIRS (append, no override)
    XDG_DATA_DIRS = lib.mkForce "${config.stylix.cursor.package}/share/icons";
  };
}
