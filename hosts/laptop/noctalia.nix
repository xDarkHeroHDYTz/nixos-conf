# Diferencias de Noctalia en el laptop: eDP-1, suspensión en idle y batería.
{ lib, ... }:

{
  imports = [ ../../home/noctalia/base.nix ];

  programs.noctalia.settings = lib.recursiveUpdate (import ../../home/noctalia/common.nix) {
    battery.warning_threshold = 15;

    hooks = {
      battery_charging = "niri msg output eDP-1 mode \"1920x1080@144.028\"";
      battery_discharging = "niri msg output eDP-1 mode \"1920x1080@60.082\"";
    };

    idle = {
      behavior_order = [
        "screen-off"
        "lock"
      ];
      behavior = {
        lock = {
          action = "lock_and_suspend";
          enabled = true;
          timeout = 300.0;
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
        "lockscreen-login-box@eDP-1"
        "lockscreen-widget-0000000000000001"
      ];
      grid = {
        cell_size = 16;
        major_interval = 4;
        visible = true;
      };
      widget = {
        "lockscreen-login-box@eDP-1" = {
          box_height = 196.0;
          box_width = 720.0;
          cx = 960.0;
          cy = 910.0;
          output = "eDP-1";
          placement_height = 1080.0;
          placement_width = 1920.0;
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
        lockscreen-widget-0000000000000001 = {
          box_height = 272.0;
          box_width = 720.0;
          cx = 960.0;
          cy = 220.0;
          output = "eDP-1";
          placement_height = 1080.0;
          placement_width = 1920.0;
          rotation = 0.0;
          type = "clock";
          settings = {
            background_opacity = 0.65;
            background_padding = 24;
            background_radius = 12;
          };
        };
      };
    };

    plugin_settings."avivbintangaringga/nix-monitor".update_command =
      "nix flake update --flake ~/.nixos-conf && sudo nixos-rebuild switch --impure --flake ~/.nixos-conf#$hostname && noctalia msg templates-apply";

    plugins.enabled = [
      "raycursive/niri-displays"
      "avivbintangaringga/nix-monitor"
      "noctalia/wallhaven"
      "kenn/keybind-cheatsheet"
      "quantinium/competitive-programming-contest-tracker"
    ];

    shell = {
      screenshot.directory = "/home/lisandro/Imágenes/Capturas de pantalla";
      session.actions = [
        {
          action = "logout";
          countdown_seconds = 0.0;
          enabled = true;
          shortcut = "2";
          variant = "default";
        }
        {
          action = "lock";
          countdown_seconds = 0.0;
          enabled = true;
          shortcut = "1";
          variant = "default";
        }
        {
          action = "lock_and_suspend";
          countdown_seconds = 0.0;
          enabled = true;
          shortcut = "3";
          variant = "default";
        }
        {
          action = "reboot";
          countdown_seconds = 0.0;
          enabled = true;
          shortcut = "4";
          variant = "default";
        }
        {
          action = "shutdown";
          countdown_seconds = 0.0;
          enabled = true;
          shortcut = "5";
          variant = "destructive";
        }
      ];
    };

    # theme.* y wallpaper.* los pone Stylix.
    theme.wallpaper_scheme = "m3-content";

    widget.control_center.enabled = false;
  };
}
