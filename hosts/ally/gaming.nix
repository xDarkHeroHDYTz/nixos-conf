# Gamescope, Steam Gaming Mode y teclas de volumen.
{
  pkgs,
  lib,
  ...
}:

let
  # Configuración de la sesión de Gamescope para 7" 1920x1080 120Hz. El wrapper
  # de nixpkgs ya agrega `--steam`, así que no debe repetirse aquí.
  gamescopeArgs = [
    # Lanza mangoapp, que es lo que controla el overlay de rendimiento del QAM de Steam.
    "--mangoapp"
    "--prefer-output"
    "*,eDP-1"
    "--xwayland-count"
    "2"
    "--default-touch-mode"
    "4" # 4 = navegación con gamepad
    "--hide-cursor-delay"
    "3000"
    "--fade-out-duration"
    "200"
    "-W"
    "1920"
    "-H"
    "1080"
    "-r"
    "120"
    "--adaptive-sync"
    # El scan-out directo evita la gestión de color de gamescope. Cargar cualquier
    # efecto ReShade fuerza la composición, lo que permite aplicar el LUT nativo
    # de modo nocturno; este shader en sí no hace nada.
    "--reshade-effect"
    "night-mode.fx"
  ];

  gamescopeEnv = {
    ENABLE_GAMESCOPE_WSI = "1";
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    GAMESCOPE_NV12_COLORSPACE = "k_EStreamColorspace_BT601";
    VKD3D_SWAPCHAIN_LATENCY_FRAMES = "3";
    WINEDLLOVERRIDES = "dxgi=n";
    vk_xwayland_wait_ready = "false";
    GAMESCOPE_DISABLE_ASYNC_FLIPS = "1";
    # Específico de AMD
    RADV_PERFTEST = "aco,nggc,rbplus,rt,sqtt";
    AMD_DEBUG = "nodcc,nodma";
    # MANGOHUD_CONFIGFILE queda sin definir a propósito: gamescope crea una
    # config temporal escribible que Steam reescribe para mostrar/ocultar el overlay del QAM.
  };

  volumeKeys = pkgs.writeShellApplication {
    name = "volume-keys";
    runtimeInputs = with pkgs; [
      wireplumber
      coreutils
      procps
    ];
    text = builtins.readFile ./volume-keys.sh;
  };
in
{
  # --- GAMESCOPE ---
  # args/env viven en `gamescopeSession` abajo; definirlos también aquí haría
  # que el wrapper los aplique dos veces.
  programs.gamescope = {
    enable = true;
    capSysNice = true;
    enableWsi = true;
  };

  # --- STEAM (la configuración base vive en system/services/gaming.nix) ---
  programs.steam = {
    extraPackages = lib.mkAfter (
      with pkgs;
      [
        goverlay
        vkbasalt
      ]
    );

    gamescopeSession = {
      enable = true;
      args = gamescopeArgs;
      env = gamescopeEnv;
      # `-steamos3` es lo que usa la sesión de gamescope de Valve; habilita el
      # controlador cliente de SteamOS que da la acción "Switch to Desktop" de Big
      # Picture. Sin él el menú existe pero su petición no tiene handler y el
      # diálogo nunca avanza.
      steamArgs = [
        "-steamos3"
        "-tenfoot"
        "-pipewire-dmabuf"
      ];
    };
  };

  # --- ENTORNO DE LA SESIÓN DE GAMESCOPE ---
  environment.sessionVariables = {
    GAMESCOPE_PREFER_OUTPUT = "*,eDP-1";
    GAMESCOPE_DEFAULT_TOUCH_MODE = "4";
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    # Fuerza Wayland para Qt/GTK en gamescope
    QT_QPA_PLATFORM = "wayland;xcb";
    GDK_BACKEND = "wayland,x11";
    # Desactiva CSD en gamescope
    GTK_CSD = "0";
  };

  # --- TECLAS DE VOLUMEN ---
  # Regla udev para symlink estable del teclado AT (evita que /dev/input/eventX cambie)
  services.udev.extraRules = ''
    SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="AT Translated Set 2 keyboard", SYMLINK+="input/ally-volume-keys"
  '';

  systemd.user.services.volume-keys = {
    description = "Teclas de volumen para Gaming Mode";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = lib.getExe volumeKeys;
      Restart = "always";
      RestartSec = 2;
      # Espera a que udev termine de procesar reglas (evita busy-wait)
      # Usa path absoluto de nix store; user services no tienen /usr/bin en PATH
      ExecStartPre = "${pkgs.systemd}/bin/udevadm settle --timeout=5";
      # Acceso al socket de PipeWire/WirePlumber para wpctl/pactl
      Environment = "PIPEWIRE_RUNTIME_DIR=/run/user/1000";
    };
  };

  # --- OPEN GAMEPAD UI ---
  programs.opengamepadui = {
    enable = true;
    package = pkgs.opengamepadui;
  };

  # --- STEAM HARDWARE (reglas udev para controles) ---
  hardware.steam-hardware.enable = true;

  # --- APPS DE GAMING FLATPAK (complementan el Steam de nixpkgs) ---
  services.flatpak.packages = lib.mkAfter [
    "com.heroicgameslauncher.hgl" # Heroic
  ];

  # --- XWAYLAND SATELLITE (para gamescope) ---
  # mangohud provee mangoapp, que gamescope --mangoapp lanza desde PATH.
  environment.systemPackages = with pkgs; [
    xwayland-satellite
    mangohud
  ];
}
