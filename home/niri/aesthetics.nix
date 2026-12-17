{
  config,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag;
in
{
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
          top-left = 12.0;
          top-right = 12.0;
          bottom-left = 12.0;
          bottom-right = 12.0;
        };
        clip-to-geometry = true;
        draw-border-with-background = false;
      }

      {
        matches = [ { app-id = "(?i)^(steam_app_.*|cs2|hoi4|efootball.exe|mpv)$"; } ];
        variable-refresh-rate = true;
      }

      {
        matches = [
          {
            app-id = "(?i)^steam$";
            title = "(?i)^notificationtoasts";
          }
          {
            app-id = "^EpicGamesLauncher$";
            title = "^Notifications$";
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
    ];

    layout = {
      default-column-width = {
        proportion = 0.5;
      };
      background-color = "transparent";
      shadow = {
        enable = true;
        softness = 24;
        spread = 2;
        offset = {
          x = 0;
          y = 4;
        };
        color = "#00000059";
        inactive-color = "#00000033";
      };

      tab-indicator = {
        enable = true;
        position = "left";
        gap = 5;
        length = {
          total-proportion = 0.75;
        };
        width = 4;
        active.color = "${c.base0D}";
        inactive.color = "${c.base03}99";
      };

      focus-ring = {
        enable = true;
        width = 2;
        active.color = "${c.base0D}e6";
        inactive.color = "${c.base01}50";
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
