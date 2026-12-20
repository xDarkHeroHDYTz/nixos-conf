# Diferencias de Noctalia en el laptop: eDP-1, suspensión en idle y batería.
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
    input.keyboard.layout = "latam";

    output."eDP-1" = {
      mode = "1920x1080@60.082";
      position = [
        0
        0
      ];
      vrr = "disabled";
    };

    # Umbriel no debe abrir la dGPU.
    drm.ignored_devices = [ "/dev/dri/by-path/pci-0000:01:00.0-render" ];
  };

  # --- CONFIGURACIÓN DE NOCTALIA ---
  imports = [ ../../home/noctalia/base.nix ];

  programs.noctalia.settings = lib.recursiveUpdate common {
    battery.warning_threshold = 15;

    # El visualizador mantiene una captura PipeWire y repintado continuo
    # (~2 % CPU y ~58 despertares/s en reposo); se quita en el laptop.
    bar.default.start = [
      "launcher"
      "wallpaper"
      "wallhaven"
      "workspaces"
      "weather"
    ];

    hooks = {
      battery_charging = "wlr-randr --output eDP-1 --mode 1920x1080@144.028Hz";
      battery_discharging = "wlr-randr --output eDP-1 --mode 1920x1080@60.082Hz";
    };

    idle.behavior."screen-off".timeout = 75.0;
    idle.behavior.lock = {
      action = "lock_and_suspend";
      enabled = true;
      timeout = 150.0;
    };

    lockscreen_widgets = {
      widget_order = [
        "lockscreen-login-box@eDP-1"
        "lockscreen-widget-0000000000000001"
      ];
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

    plugin_settings."marccvictoria/llamanager".launcher = "bonsai-2:9b";

    # El plugin consulta OBS cada 2.5 s lanzando Python y pgrep; en el laptop
    # basta cada 30 s (máximo permitido) para reducir despertares.
    plugin_settings."ayagmar/obs-control".poll_interval_ms = 30000;

    # nix-monitor ejecuta su chequeo local cada 10 s (fijo en el plugin) y
    # consultas remotas/estadísticas pesadas cada 60 min por defecto.
    # Espaciar estas últimas reduce red y disco en batería.
    plugin_settings."avivbintangaringga/nix-monitor" = {
      update_check_interval = 720;
      generation_check_interval = 720;
      system_stats_check_interval = 1440;
    };
  };

  # WirePlumber deja activa la HDA de la dGPU (0000:01:00.1) tras el primer
  # arranque de la sesión y con ella la RTX; reiniciarlo más tarde la suspende.
  # Reintenta por si el primer reinicio cae en pleno arranque de la sesión.
  # shortcut: parche de sesión; quitar si WirePlumber/NVIDIA lo corrigen.
  systemd.user.services.wireplumber-hda-unstick = {
    Unit = {
      Description = "Reinicia WirePlumber para permitir suspender la dGPU";
      Wants = [ "wireplumber.service" ];
      After = [ "wireplumber.service" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellScript "wireplumber-hda-unstick" ''
        hda=/sys/bus/pci/devices/0000:01:00.1/power/runtime_status
        for _ in 1 2 3 4; do
          if [ "$(${pkgs.coreutils}/bin/cat "$hda")" = suspended ]; then
            exit 0
          fi
          ${pkgs.coreutils}/bin/sleep 5
          ${pkgs.systemd}/bin/systemctl --user stop wireplumber.service
          ${pkgs.coreutils}/bin/sleep 5
          ${pkgs.systemd}/bin/systemctl --user start wireplumber.service
          ${pkgs.coreutils}/bin/sleep 3
        done
      ''}";
    };
  };
}
