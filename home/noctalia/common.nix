# Puntos en común de Noctalia para pc y laptop. Cada host parte de este
# attrset y aplica sus diferencias con lib.recursiveUpdate, que fusiona los
# attrsets anidados; las listas se reemplazan completas.
{
  config,
  inputs,
  pkgs,
  ...
}:

let
  # El parser TOML de umbriel-keybinds 1.8.1 agota el CPU budget con muchas
  # bindings; el parche evita patrones Lua en el camino común. Quitar cuando
  # el plugin upstream lo incluya.
  keybindsSource = pkgs.runCommand "noctalia-umbriel-keybinds-patched" { } ''
    mkdir -p $out/umbriel-keybinds
    cp -R ${inputs.noctalia-plugins-community}/umbriel-keybinds/. $out/umbriel-keybinds/
    chmod -R u+w $out/umbriel-keybinds
    ${pkgs.patch}/bin/patch -d $out/umbriel-keybinds -p1 < ${./umbriel-keybinds-toml-budget.patch}
  '';
in
{
  audio.enable_overdrive = true;
  backdrop.enabled = true;

  bluetooth = {
    connect_when_enabled = true;
    connection_notifications = true;
  };

  dock = {
    reserve_space = false;
    show_dots = true;
    smart_auto_hide = true;
  };

  wallpaper = {
    default.path = config.stylix.image;
    directory = "${config.xdg.dataHome}/wallpapers";
  };

  bar.default = {
    background_opacity = config.stylix.opacity.desktop;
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

  idle = {
    behavior_order = [
      "screen-off"
      "lock"
    ];
    behavior."screen-off" = {
      action = "screen_off";
      enabled = true;
      timeout = 150.0;
    };
  };

  location.auto_locate = true;

  # Base de la pantalla de bloqueo; cada host define sus widgets y posiciones.
  lockscreen_widgets = {
    enabled = true;
    schema_version = 2;
    grid = {
      cell_size = 16;
      major_interval = 4;
      visible = true;
    };
  };

  nightlight = {
    enabled = true;
    temperature_night = 3500;
  };

  plugins.enabled = [
    "noctalia/wallhaven"
    "noctalia/bitwarden"
    "jonilchan/display-manager"
    "avivbintangaringga/nix-monitor"
    "quantinium/competitive-programming-contest-tracker"
    "marccvictoria/llamanager"
    "ayagmar/obs-control"
    "soul/umbriel-keybinds"
    "thaer99ob/default-apps"
  ];

  plugin_settings = {
    "avivbintangaringga/nix-monitor" = {
      # Solo reconstruye el lock actual; `nix flake update` se hace a mano en
      # una terminal y se revisa antes de cambiar la generación.
      update_command = "sudo nixos-rebuild switch --flake ~/.nixos-conf#$(hostname -s)";
      clean_command = "sudo nix-collect-garbage -d";
      optimize_command = "sudo nix-store --optimise -vv";
      # El chequeo local es fijo cada 10 s; espaciar las consultas pesadas
      # reduce red y disco sin cambiar la funcionalidad (se pueden forzar a mano).
      update_check_interval = 720;
      generation_check_interval = 720;
      system_stats_check_interval = 1440;
    };
    # Bloquea la bóveda tras 60 min y limpia el portapapeles a los 30 s.
    "noctalia/bitwarden" = {
      clear_clipboard_seconds = 30;
      vault_timeout = "60";
    };
    "noctalia/wallhaven".download_dir = "${config.xdg.dataHome}/wallpapers";
    "quantinium/competitive-programming-contest-tracker".panel_placement = "attached";
    "marccvictoria/llamanager".panel_placement = "attached";
    "ayagmar/obs-control" = {
      # No abrir la carpeta de grabaciones al detener una grabación.
      open_videos_after_stop = false;
      # Consulta OBS lanzando Python y pgrep; el máximo reduce despertares.
      poll_interval_ms = 30000;
    };
  };

  # Plugins desde el almacén de Nix, sin descargas en tiempo de ejecución.
  plugins.source = [
    {
      name = "official";
      kind = "path";
      location = "${inputs.noctalia-plugins-official}";
      enabled = true;
    }
    {
      name = "community";
      kind = "path";
      location = "${inputs.noctalia-plugins-community}";
      enabled = true;
    }
    {
      name = "local";
      kind = "path";
      location = "${keybindsSource}";
      enabled = true;
    }
  ];

  shell = {
    launch_apps_as_systemd_services = true;
    polkit_agent = true;
    screen_time_enabled = true;
    avatar_path = "${config.home.homeDirectory}/.face";
    screenshot.directory = "${config.home.homeDirectory}/Imágenes/Capturas de pantalla";
    launcher = {
      categories = false;
      compact = true;
      layout = "simple";
    };
    panel = {
      borders = false;
      transparency_mode = "soft";
    };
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
      title_scroll = "on_hover";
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
