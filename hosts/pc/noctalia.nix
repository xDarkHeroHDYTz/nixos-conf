# Diferencias de Noctalia en el PC: dos monitores DP, OpenRGB y llama/Ollama.
{ lib, ... }:

{
  imports = [ ../../home/noctalia/base.nix ];

  programs.noctalia.settings = lib.recursiveUpdate (import ../../home/noctalia/common.nix) {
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
        "screen-off" = {
          action = "screen_off";
          enabled = true;
          timeout = 150.0;
        };
      };
    };

    lockscreen_widgets = {
      enabled = true;
      schema_version = 2;
      widget_order = [
        "lockscreen-login-box@winit"
        "lockscreen-login-box@DP-3"
        "lockscreen-login-box@DP-2"
        "lockscreen-widget-0000000000000001"
      ];
      grid = {
        cell_size = 16;
        major_interval = 4;
        visible = true;
      };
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

    plugin_settings = {
      "avivbintangaringga/nix-monitor".update_command =
        "nix flake update --flake ~/.nixos-conf && sudo nixos-rebuild switch --flake ~/.nixos-conf#$hostname";
      "marccvictoria/llamanager" = {
        launcher = "ornith-1.5:9b";
        panel_placement = "attached";
      };
      "mindnbytes/nix-status".flake_dir = "/home/lisandro/.nixos-conf/.git";
    };

    plugins.enabled = [
      "noctalia/wallhaven"
      "noctalia/bitwarden"
      "avivbintangaringga/nix-monitor"
      "kenn/keybind-cheatsheet"
      "quantinium/competitive-programming-contest-tracker"
      "marccvictoria/llamanager"
    ];

    shell = {
      launcher.providers.calculator.global = false;
      screenshot.directory = "~/Imágenes/Capturas de pantalla";
    };

    theme = {
      community_palette = "ADW";
      wallpaper_scheme = "m3-tonal-spot";
    };

    wallpaper = {
      directory = "/home/lisandro/.nixos-conf/wallpapers";
      transition_on_startup = true;
      monitors = {
        DP-2.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-xlger3.jpg";
        DP-3.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-xlger3.jpg";
      };
    };

    widget.media.title_scroll = "on_hover";
  };
}
