# Diferencias de Noctalia en el PC: dos monitores DP, OpenRGB y llama/Ollama.
{
  config,
  lib,
  inputs,
  pkgs,
  ...
}:

let
  common = import ../../home/noctalia/common.nix { inherit config inputs pkgs; };
in
{
  # --- CONFIGURACIÓN DE UMBRIEL ---
  programs.umbriel.settings = {
    # Aplicaciones que se abren al iniciar sesión en este PC.
    general.autostart = lib.mkForce [
      "noctalia"
      "obsidian"
      "librewolf"
      "discord-phoenix"
      "steam"
    ];

    # Ubicación fija de las ventanas de inicio en DP-2 (abajo) y DP-3 (arriba).
    # LibreWolf se distingue por el título de la pestaña activa (Google Drive /
    # YouTube); si cambian esas páginas, actualizar los regex de título.
    window_rule = lib.mkForce (
      (import ../../home/umbriel/base-window-rules.nix)
      ++ [
        # DP-2, escritorio 1: Obsidian y Google Drive en pestañas.
        {
          match = {
            app_id = "^md\\.obsidian\\.Obsidian$";
            at_startup = true;
          };
          default_output = "DP-2";
          default_workspace = 1;
          default_scrolling_column = "drive";
          default_scrolling_column_order = 10;
          default_column_display = "tabbed";
          default_focused = false;
        }

        {
          match = {
            app_id = "^librewolf$";
            title = "Google Drive";
            at_startup = true;
          };
          default_output = "DP-2";
          default_workspace = 1;
          default_scrolling_column = "drive";
          default_scrolling_column_order = 20;
          default_column_display = "tabbed";
          default_maximize = true;
          default_focused = true;
        }

        # DP-3, escritorio 1: Discord y YouTube en pestañas.
        {
          match = {
            app_id = "^com\\.discord\\.libdiscord$";
            at_startup = true;
          };
          default_output = "DP-3";
          default_workspace = 1;
          default_scrolling_column = "youtube";
          default_scrolling_column_order = 10;
          default_column_display = "tabbed";
          default_focused = false;
        }

        {
          match = {
            app_id = "^librewolf$";
            title = "YouTube";
            at_startup = true;
          };
          default_output = "DP-3";
          default_workspace = 1;
          default_scrolling_column = "youtube";
          default_scrolling_column_order = 20;
          default_column_display = "tabbed";
          default_maximize = true;
          default_focused = false;
        }

        # DP-2, escritorio 2: Steam maximizado.
        {
          match = {
            app_id = "^steam$";
            title = "^Steam";
            at_startup = true;
          };
          default_output = "DP-2";
          default_workspace = 2;
          default_maximize = true;
          default_focused = true;
        }
      ]
    );

    input.keyboard = {
      layout = "us";
      variant = "altgr-intl";
    };

    output = {
      "DP-3" = {
        mode = "2560x1440@180.002";
        position = [
          0
          (-1440)
        ];
        vrr = "fullscreen";
        hdr = "auto";
      };

      "DP-2" = {
        mode = "2560x1440@280.099";
        position = [
          0
          0
        ];
        vrr = "fullscreen";
        hdr = "auto";
        focus_at_startup = true;
      };
    };
  };

  # --- CONFIGURACIÓN DE NOCTALIA ---
  imports = [ ../../home/noctalia/base.nix ];

  programs.noctalia.settings = lib.recursiveUpdate common {
    battery.device."/org/freedesktop/UPower/devices/mouse_hidpp_battery_0".warning_threshold = 15;

    calendar.account.personal_google = {
      color = "primary";
      type = "google";
    };

    control_center.width = 750;

    desktop_widgets = {
      schema_version = 2;
      widget_order = [ ];
      grid = {
        cell_size = 16;
        major_interval = 4;
        visible = true;
      };
      widget = { };
    };

    hooks.started = "sleep 12 && openrgb -p On";

    idle = {
      behavior_order = [
        "screen-off"
        "OpenRGB"
        "lock"
      ];
      behavior = {
        OpenRGB = {
          action = "command";
          command = "openrgb -p Off";
          enabled = true;
          resume_command = "sleep 10 && openrgb -p On";
          timeout = 600.0;
        };
        lock = {
          action = "lock_and_suspend";
          enabled = false;
          timeout = 600.0;
        };
      };
    };

    lockscreen_widgets = {
      widget_order = [
        "lockscreen-login-box@winit"
        "lockscreen-login-box@DP-3"
        "lockscreen-login-box@DP-2"
        "lockscreen-widget-0000000000000001"
      ];
      widget = {
        "lockscreen-login-box@DP-2" = {
          box_height = 196.0;
          box_width = 720.0;
          cx = 1280.0;
          cy = 1262.0;
          output = "DP-2";
          placement_height = 1440.0;
          placement_width = 2560.0;
          rotation = 0.0;
          type = "login_box";
          settings = {
            background_color = "surface_container";
            background_opacity = 0.65;
            background_radius = 12.0;
            center_password_text = false;
            input_opacity = 1.0;
            input_radius = 6.0;
            layout = "regular";
            show_caps_lock = true;
            show_keyboard_layout = true;
            show_login_button = true;
            show_media = true;
            show_password_reveal = true;
            show_session_buttons = true;
            show_unlock_hint = false;
            show_weather = true;
          };
        };
        "lockscreen-login-box@DP-3" = {
          box_height = 196.0;
          box_width = 720.0;
          cx = 1280.0;
          cy = 1321.0;
          output = "DP-3";
          placement_height = 1440.0;
          placement_width = 2560.0;
          rotation = 0.0;
          type = "login_box";
          settings = {
            background_color = "surface_container";
            background_opacity = 0.88;
            background_radius = 12.0;
            center_password_text = false;
            input_opacity = 1.0;
            input_radius = 6.0;
            layout = "regular";
            show_caps_lock = true;
            show_keyboard_layout = true;
            show_login_button = true;
            show_media = true;
            show_password_reveal = true;
            show_session_buttons = true;
            show_unlock_hint = true;
            show_weather = true;
          };
        };
        "lockscreen-login-box@winit" = {
          box_height = 196.0;
          box_width = 720.0;
          cx = 628.0;
          cy = 1255.0;
          output = "winit";
          placement_height = 1374.0;
          placement_width = 1256.0;
          rotation = 0.0;
          type = "login_box";
          settings = {
            background_color = "surface_container";
            background_opacity = 0.88;
            background_radius = 12.0;
            center_password_text = false;
            input_opacity = 1.0;
            input_radius = 6.0;
            layout = "regular";
            show_caps_lock = true;
            show_keyboard_layout = true;
            show_login_button = true;
            show_media = true;
            show_password_reveal = true;
            show_session_buttons = true;
            show_unlock_hint = true;
            show_weather = true;
          };
        };
        lockscreen-widget-0000000000000001 = {
          box_height = 288.0;
          box_width = 720.0;
          cx = 1280.0;
          cy = 224.0;
          output = "DP-2";
          placement_height = 1440.0;
          placement_width = 2560.0;
          rotation = 0.0;
          type = "clock";
          settings.background_opacity = 0.65;
        };
      };
    };

    plugin_settings."marccvictoria/llamanager".launcher = "ornith-1.5:9b";
  };
}
