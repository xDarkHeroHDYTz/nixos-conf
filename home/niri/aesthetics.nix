{ config, ... }:

{
  imports = [
    ./include-effects.nix # Aplicar efecto blur (No incluido en el flake).
  ];

  # Oculta los botones de control de ventana al usar niri
  programs.ghostty = {
    settings = {
      window-decoration = false;
    };
  };

  programs.niri.settings = {
    layer-rules = [
      {
        matches = [ { namespace = "^noctalia-backdrop"; } ];
        place-within-backdrop = true;
      }
    ];

    overview = {
      workspace-shadow = {
        enable = false;
      };
    };

    debug.honor-xdg-activation-with-invalid-serial = true;

    window-rules = [
      {
        geometry-corner-radius = {
          top-left = 20.0;
          top-right = 20.0;
          bottom-left = 20.0;
          bottom-right = 20.0;
        };
        clip-to-geometry = true;
      }

      {
        matches = [ { is-active = false; } ];
        opacity = 0.96;
      }

      {
        matches = [ { app-id = "^mpv$"; } ];
        variable-refresh-rate = true;
      }

      {
        matches = [ { app-id = "(?i)^(steam_app_.*|cs2|hoi4|efootball.exe)$"; } ];
        variable-refresh-rate = true;
      }

      {
        matches = [
          {
            app-id = "(?i)^steam$";
            title = "(?i)^notificationtoasts";
          }
        ];
        open-floating = true;
        open-focused = false;
        default-floating-position = {
          x = 12;
          y = 12;
          relative-to = "top-right";
        };
      }

      # El aviso de Epic abre una ventana "Notifications" que hereda el tamaño
      # del tile y ocupa media pantalla; se ancla como toast arriba a la derecha.
      {
        matches = [
          {
            app-id = "^EpicGamesLauncher$";
            title = "^Notifications$";
          }
        ];
        open-floating = true;
        open-focused = false;
        default-column-width.fixed = 400;
        default-window-height.fixed = 260;
        default-floating-position = {
          x = 12;
          y = 12;
          relative-to = "top-right";
        };
      }
    ];

    layout = {
      default-column-width = {
        proportion = 0.5;
      };
      background-color = "transparent";
      shadow.enable = true;

      tab-indicator = {
        enable = true;
        position = "left";
        gap = 5;
        length = {
          total-proportion = 0.75;
        };
        width = 5;
        active = {
          gradient = {
            from = "${config.lib.stylix.colors.withHashtag.base0D}";
            to = "${config.lib.stylix.colors.withHashtag.base0C}";
            angle = 45;
          };
        };
        inactive = {
          color = "${config.lib.stylix.colors.withHashtag.base02}B0";
        };
      };

      focus-ring = {
        enable = true;
        width = 2;
        active.gradient = {
          from = "${config.lib.stylix.colors.withHashtag.base0D}a0";
          to = "${config.lib.stylix.colors.withHashtag.base0C}20";
          angle = 45;
          relative-to = "workspace-view";
        };
        inactive.color = "${config.lib.stylix.colors.withHashtag.base01}50";
      };

      border = {
        enable = false;
        width = 0;
      };
    };

    prefer-no-csd = true;

    animations = {
      slowdown = 1.0;

      workspace-switch.kind.spring = {
        damping-ratio = 0.82;
        stiffness = 1000;
        epsilon = 0.0001;
      };

      window-open.kind.easing = {
        duration-ms = 140;
        curve = "ease-out-expo";
      };

      window-close.kind.easing = {
        duration-ms = 90;
        curve = "ease-out-quad";
      };

      horizontal-view-movement.kind.spring = {
        damping-ratio = 0.85;
        stiffness = 950;
        epsilon = 0.0001;
      };

      window-movement.kind.spring = {
        damping-ratio = 0.80;
        stiffness = 1100;
        epsilon = 0.0001;
      };

      window-resize.kind.spring = {
        damping-ratio = 0.85;
        stiffness = 1000;
        epsilon = 0.0001;
      };

      overview-open-close.kind.spring = {
        damping-ratio = 0.78;
        stiffness = 900;
        epsilon = 0.0001;
      };
    };
  };
}
