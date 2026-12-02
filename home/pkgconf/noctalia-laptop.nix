{ config, lib, ... }:

{
  programs.noctalia = {
    enable = true;
    systemd.enable = true;

    # Config real del laptop desde ~/.local/state/noctalia/settings.toml
    # y ~/.config/noctalia/config.toml. Stylix aporta theme.* y opacidades.
    # La api_key de wallhaven es un secreto: va por sops en un TOML aparte.
    settings = {
      audio.enable_overdrive = true;
      backdrop.enabled = true;

      bar.default = {
        capsule_fill = "surface";
        capsule_padding = 10.0;
        center = [
          "nix-monitor"
          "clock"
        ];
        contact_shadow = true;
        end = [
          "media"
          "tray"
          "notifications"
          "clipboard"
          "network"
          "bluetooth"
          "volume"
          "brightness"
          "battery"
          "session"
        ];
        font_weight = 400;
        margin_ends = 0;
        padding = 10;
        start = [
          "launcher"
          "wallpaper"
          "wallhaven"
          "workspaces"
          "weather"
          "audio_visualizer"
        ];
        widget_spacing = 8;
      };

      battery.warning_threshold = 15;

      brightness.enable_ddcutil = true;

      calendar.enabled = true;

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

      location.auto_locate = true;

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

      nightlight = {
        enabled = true;
        temperature_night = 3500;
      };

      plugin_settings = {
        "avivbintangaringga/nix-monitor" = {
          clean_command = "sudo nix-collect-garbage -d";
          optimize_command = "sudo nix-store --optimise -vv";
          update_command = "nix flake update --flake ~/.nixos-conf && sudo nixos-rebuild switch --impure --flake ~/.nixos-conf#$hostname && noctalia msg templates-apply";
        };
        "quantinium/competitive-programming-contest-tracker".panel_placement = "attached";
      };

      plugins.enabled = [
        "raycursive/niri-displays"
        "avivbintangaringga/nix-monitor"
        "noctalia/wallhaven"
        "kenn/keybind-cheatsheet"
        "quantinium/competitive-programming-contest-tracker"
      ];

      shell = {
        launch_apps_as_systemd_services = true;
        polkit_agent = true;
        screen_time_enabled = true;
        settings_window_translucent = true;
        launcher = {
          categories = false;
          compact = true;
          layout = "simple";
        };
        panel.transparency_mode = "soft";
        screen_corners.enabled = true;
        screenshot.directory = "/home/lisandro/Imágenes/Capturas de pantalla";
        session.actions = [
          { action = "logout"; countdown_seconds = 0.0; enabled = true; shortcut = "2"; variant = "default"; }
          { action = "lock"; countdown_seconds = 0.0; enabled = true; shortcut = "1"; variant = "default"; }
          { action = "lock_and_suspend"; countdown_seconds = 0.0; enabled = true; shortcut = "3"; variant = "default"; }
          { action = "reboot"; countdown_seconds = 0.0; enabled = true; shortcut = "4"; variant = "default"; }
          { action = "shutdown"; countdown_seconds = 0.0; enabled = true; shortcut = "5"; variant = "destructive"; }
        ];
      };

      theme = {
        custom_palette = "stylix";
        mode = "dark";
        wallpaper_scheme = "m3-content";
        templates = {
          community_ids = [
            "obsidian"
            "obs"
          ];
          enable_builtin_templates = false;
        };
      };

      wallpaper = {
        directory = "/home/lisandro/.nixos-conf/wallpapers";
        transition_on_startup = true;
        default.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-o5zoy5.jpg";
        monitors.eDP-1.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-o5zoy5.jpg";
      };

      widget = {
        audio_visualizer = {
          bands = 32;
          width = 128;
        };
        brightness.show_label = false;
        clock.anchor = true;
        control_center.enabled = false;
        media = {
          hide_when_no_media = true;
          max_length = 256;
        };
        network.show_label = false;
        nix-monitor = {
          show_text = false;
          type = "avivbintangaringga/nix-monitor:nix-monitor";
        };
        volume.show_label = false;
        wallhaven.type = "noctalia/wallhaven:wallhaven";
        weather.show_condition = false;
      };
    };
  };

  # Noctalia lee y fusiona todos los *.toml de su carpeta de config: el secreto
  # vive en un archivo propio renderizado por sops, nunca en el store.
  sops.templates."noctalia-wallhaven.toml" = {
    path = "${config.xdg.configHome}/noctalia/wallhaven.toml";
    content = ''
      [plugin_settings."noctalia/wallhaven"]
      api_key = "${config.sops.placeholder.wallhaven_api_key}"
    '';
  };

  systemd.user.services.noctalia = {
    Unit = {
      BindsTo = lib.mkForce [ "niri.service" ];
      PartOf = lib.mkForce [ "niri.service" ];
      After = lib.mkForce [ "niri.service" ];
    };
    Install = {
      WantedBy = lib.mkForce [ "niri.service" ];
    };
  };
}
