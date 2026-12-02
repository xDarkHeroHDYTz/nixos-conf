{ config, lib, ... }:

{
  programs.noctalia = {
    enable = true;
    systemd.enable = true;

    # Config que vivía en ~/.local/state/noctalia/settings.toml (overrides en
    # runtime). Stylix ya aporta theme.*, las opacidades y wallpaper.default.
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

      battery.device."/org/freedesktop/UPower/devices/mouse_hidpp_battery_0".warning_threshold = 15;

      brightness.enable_ddcutil = true;

      calendar = {
        enabled = true;
        account.personal_google = {
          color = "primary";
          type = "google";
        };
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

      location.auto_locate = true;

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

      nightlight = {
        enabled = true;
        temperature_night = 3500;
      };

      plugin_settings = {
        "avivbintangaringga/nix-monitor" = {
          clean_command = "sudo nix-collect-garbage -d";
          optimize_command = "sudo nix-store --optimise -vv";
          update_command = "nix flake update --flake ~/.nixos-conf && sudo nixos-rebuild switch --impure --flake ~/.nixos-conf#$hostname";
        };
        "marccvictoria/llamanager" = {
          launcher = "ornith-1.5:9b";
          panel_placement = "attached";
        };
        "mindnbytes/nix-status".flake_dir = "/home/lisandro/.nixos-conf/.git";
        "quantinium/competitive-programming-contest-tracker".panel_placement = "attached";
      };

      plugins.enabled = [
        "noctalia/wallhaven"
        "avivbintangaringga/nix-monitor"
        "kenn/keybind-cheatsheet"
        "quantinium/competitive-programming-contest-tracker"
        "marccvictoria/llamanager"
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
          providers.calculator.global = false;
        };
        panel.transparency_mode = "soft";
        screen_corners.enabled = true;
        screenshot.directory = "~/Imágenes/Capturas de pantalla";
      };

      theme = {
        community_palette = "ADW";
        wallpaper_scheme = "m3-tonal-spot";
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
        monitors = {
          DP-2.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-xlger3.jpg";
          DP-3.path = "/home/lisandro/.nixos-conf/wallpapers/wallhaven-xlger3.jpg";
        };
      };

      widget = {
        audio_visualizer = {
          bands = 32;
          width = 128;
        };
        brightness.show_label = false;
        clock.anchor = true;
        media = {
          hide_when_no_media = true;
          max_length = 256;
          title_scroll = "on_hover";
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
