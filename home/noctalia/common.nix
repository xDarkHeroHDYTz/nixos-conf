# Puntos en común de Noctalia para pc y laptop. Cada host parte de este
# attrset y aplica sus diferencias con lib.recursiveUpdate (el merge de
# módulos de `programs.noctalia.settings` es superficial: gana el último).
{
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

  brightness.enable_ddcutil = true;
  calendar.enabled = true;
  location.auto_locate = true;

  nightlight = {
    enabled = true;
    temperature_night = 3500;
  };

  plugin_settings = {
    "avivbintangaringga/nix-monitor" = {
      update_command = "nix flake update --flake ~/.nixos-conf && sudo nixos-rebuild switch --flake ~/.nixos-conf#$hostname";
      clean_command = "sudo nix-collect-garbage -d";
      optimize_command = "sudo nix-store --optimise -vv";
    };
    # Bloquea la bóveda tras 60 min y limpia el portapapeles a los 30 s.
    "noctalia/bitwarden" = {
      clear_clipboard_seconds = 30;
      vault_timeout = "60";
    };
    "quantinium/competitive-programming-contest-tracker".panel_placement = "attached";
  };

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
  };

  theme.templates = {
    community_ids = [
      "obsidian"
      "obs"
    ];
    enable_builtin_templates = false;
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
}
