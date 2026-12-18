{
  config,
  pkgs,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag;
in
{
  # Oculta los botones de control de ventana al usar Umbriel
  programs.ghostty = {
    settings = {
      window-decoration = false;
    };
  };

  programs.umbriel.settings = {
    general = {
      show_cheatsheet = false;
      focus_on_activate = true;
      autostart = [ "noctalia" ];
    };

    # Permite cambiar resoluciones desde el panel de displays sin tocar el
    # config.toml declarativo (los cambios duran lo que la sesión).
    environment.NOCTALIA_UMBRIEL_EDIT = "1";

    appearance = {
      prefer_no_csd = true;
      border_width = 2;
      outer_border_width = 0;
      corner_radius = 12;

      shadow = {
        enabled = true;
        softness = 24;
        offset_x = 0;
        offset_y = 4;
      };

      tab_bar = {
        style = "indicator";
        position = "left";
        height = 4;
        tab_gap = 5;
        hide_when_single = false;
      };

      blur = {
        enabled = true;
        optimized = true;
        passes = 2;
        radius = 3;
        noise = 0.02;
        brightness = 0.9;
        contrast = 0.9;
        saturation = 1.1;
      };
    };

    colors = {
      # Mismo acento que Stylix/Noctalia (cheatsheet, títulos y efectos).
      accent_primary = c.base0D;
      accent_secondary = c.base0E;
      warning = c.base0A;
      error = c.base08;

      shadow = "#00000059";
      backdrop = "#00000000";

      border = {
        focused = "${c.base0D}e6";
        unfocused = "${c.base01}50";
      };

      tab_bar = {
        active = "${c.base0D}";
        active_unfocused = "${c.base03}99";
      };

      overview = {
        workspace_background = "#00000000";
        badge = c.base0D;
      };
    };

    layout = {
      gap = 16;

      scrolling = {
        default_extent_fraction = 0.5;
      };
    };

    # Efectos GLSL incluidos; se activan con los bindings de la capa "effects"
    # (Mod+Alt+E) o con `umbriel msg effect-*`.
    include.files = [
      "${pkgs.umbriel}/share/umbriel/effects/border/audio/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/border/pulse/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/cursor/glow/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/cursor/trail/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/cursor/trail-path/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/screen/vignette/effect.toml"
      "${pkgs.umbriel}/share/umbriel/effects/window/scanlines/effect.toml"
    ];

    effects.pool = {
      borders = {
        kind = "border";
        choose = [
          "audio"
          "pulse"
        ];
      };
      cursors = {
        kind = "cursor";
        choose = [
          "glow"
          "trail"
          "trail-path"
        ];
      };
      screens = {
        kind = "screen";
        choose = [ "vignette" ];
      };
      windows = {
        kind = "window";
        choose = [ "scanlines" ];
      };
    };

    animation = {
      enabled = true;

      windows_in = {
        enabled = true;
        duration_ms = 140;
        curve = "0.16,1,0.3,1";
      };

      windows_out = {
        enabled = true;
        duration_ms = 90;
        curve = "0.25,0.46,0.45,0.94";
      };

      windows_move = {
        enabled = true;
        curve = "spring:0.80,1100";
      };

      windows_resize = {
        enabled = true;
        curve = "spring:0.85,1000";
      };

      workspaces = {
        enabled = true;
        style = "slide";
        curve = "spring:0.82,1000";
      };

      overview = {
        enabled = true;
        curve = "spring:0.78,900";
        workspace_curve = "spring:0.78,900";
      };
    };

    layer_rule = [
      {
        match.namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd)$";
        blur = true;
        blur_ignore_alpha = 0.6;
        blur_optimized = false;
      }
    ];

    window_rule = [
      {
        match = {
          app_id = "^steam$";
          title = "^[Nn]otification[Tt]oasts$";
        };
        default_floating = true;
        default_focused = false;
        default_position = {
          x = 12;
          y = 12;
          anchor = "top_right";
        };
      }

      {
        match = {
          app_id = "^EpicGamesLauncher$";
          title = "^[Nn]otifications$";
        };
        default_floating = true;
        default_focused = false;
        default_position = {
          x = 12;
          y = 12;
          anchor = "top_right";
        };
      }

      # El selector de compartición del portal XDG se abre como ventana flotante.
      {
        match = {
          app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
          title = "^Share a screen or window$";
        };
        default_floating = true;
      }
    ];
  };
}
