{
  pkgs,
  lib,
  config,
  ...
}:

let
  # Gamescope session configuration for 7" 1920x1080 120Hz
  gamescopeArgs = [
    "--prefer-output"
    "*,eDP-1"
    "--xwayland-count"
    "2"
    "--default-touch-mode"
    "4" # 4 = gamepad navigation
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
    "--steam"
  ];

  gamescopeEnv = {
    # Fix intel color corruption (not applicable to AMD but harmless)
    INTEL_DEBUG = "norbc";
    mesa_glthread = "true";
    ENABLE_GAMESCOPE_WSI = "1";
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    GAMESCOPE_NV12_COLORSPACE = "k_EStreamColorspace_BT601";
    VKD3D_SWAPCHAIN_LATENCY_FRAMES = "3";
    WINEDLLOVERRIDES = "dxgi=n";
    vk_xwayland_wait_ready = "false";
    GAMESCOPE_DISABLE_ASYNC_FLIPS = "1";
    # AMD-specific
    RADV_PERFTEST = "aco,nggc,rbplus,rt,sqtt";
    AMD_DEBUG = "nodcc,nodma";
    # MangoHud defaults (can be overridden per-game)
    MANGOHUD_CONFIGFILE = "$${XDG_CONFIG_HOME:-$HOME/.config}/mangohud/mangohud.cfg";
  };
in
{
  # --- GAMESCOPE SESSION COMPOSITOR ---
  programs.gamescope = {
    enable = true;
    package = pkgs.gamescope;
    capSysNice = true;
    args = gamescopeArgs;
    env = gamescopeEnv;
    enableWsi = true;
  };

  # --- STEAM WITH GAMESCOPE SESSION ---
  programs.steam = {
    enable = true;
    extraPackages = with pkgs; [
      gamemode
      pkgsi686Linux.gamemode
      mangohud
      pkgsi686Linux.mangohud
      goverlay
      vkbasalt
      protonup-qt
    ];
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = true;

    gamescopeSession = {
      enable = true;
      args = gamescopeArgs;
      env = gamescopeEnv;
      # `-steamos3` is what Valve's own gamescope session uses; it enables the
      # SteamOS client controller that provides Big Picture's "Switch to
      # Desktop" action. Without it the menu item exists but its request has no
      # handler and the dialog never progresses.
      steamArgs = [
        "-steamos3"
        "-tenfoot"
        "-pipewire-dmabuf"
      ];
    };
  };

  # --- GAMEMODE ---
  programs.gamemode = {
    enable = true;
    enableRenice = true;
    settings = {
      general = {
        renice = 10;
        ioprio = 0;
        inhibit_screensaver = 1;
      };
      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 0;
      };
    };
  };

  # --- MANGOHUD (system-wide available via Steam extraPackages, enabled per-game via MANGOHUD=1) ---
  # Configured via home-manager: programs.mangohud.enable = true

  # --- OPENGAMEPADUI (Optional: alternative to Steam Gaming Mode) ---
  # Disabled by default - Steam Gaming Mode is primary
  # programs.opengamepadui = {
  #   enable = false;
  #   gamescopeSession.enable = false;
  #   inputplumber.enable = false;
  #   powerstation.enable = false;
  # };

  # --- PROTON COMPAT TOOLS ---
  # proton-ge-custom and proton-plus available via steam extraPackages

  # --- RETROARCH (optional emulation) ---
  # environment.systemPackages = with pkgs; [
  #   (retroarch.withCores (cores: with cores; [
  #     beetle-psx-hw
  #     flycast
  #     mupen64plus-next
  #     snes9x
  #     mgba
  #   ]))
  #   retroarch-assets
  #   retroarch-joypad-autoconfig
  # ];

  # --- FLATPAK GAMING APPS ---
  services.flatpak.packages = with pkgs.flatpak; [
    "org.vinegarhq.Sober" # Proton wrapper
    "com.valvesoftware.Steam" # Flatpak Steam (alternative)
    "net.davidotek.pupgui2" # ProtonUp-Qt
    "com.heroicgameslauncher.hgl" # Heroic
  ];

  # --- STEAM HARDWARE (udev rules for controllers) ---
  hardware.steam-hardware.enable = true;

  # --- GRAPHICS 32-BIT ---
  hardware.graphics.enable32Bit = true;

  # --- XWAYLAND SATELLITE (for gamescope) ---
  environment.systemPackages = with pkgs; [
    xwayland-satellite
  ];
}
