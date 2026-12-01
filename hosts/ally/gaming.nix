{ pkgs, lib, ... }:

let
  # Gamescope session configuration for 7" 1920x1080 120Hz. The nixpkgs session
  # wrapper already adds `--steam`, so it must not be repeated here.
  gamescopeArgs = [
    # Spawns mangoapp, which is what Steam's QAM performance overlay controls.
    "--mangoapp"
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
    # Direct scan-out bypasses gamescope's color management. Loading any
    # ReShade effect forces composition, which lets the native night-mode LUT
    # apply; this shader itself is a no-op.
    "--reshade-effect"
    "night-mode.fx"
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
    # MANGOHUD_CONFIGFILE is left unset on purpose: gamescope creates a
    # writable temp config that Steam rewrites to show/hide the QAM overlay.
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
  # args/env live in `gamescopeSession` below; setting them here too would make
  # the wrapper apply them twice (the session command line ended up with
  # duplicated flags before).
  programs.gamescope = {
    enable = true;
    capSysNice = true;
    enableWsi = true;
  };

  # --- STEAM (base configuration lives in system/services/gaming.nix) ---
  programs.steam = {
    extraPackages = lib.mkAfter (
      with pkgs;
      [
        mangohud
        pkgsi686Linux.mangohud
        goverlay
        vkbasalt
      ]
    );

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

  # --- GAMESCOPE SESSION ENVIRONMENT ---
  environment.sessionVariables = {
    GAMESCOPE_PREFER_OUTPUT = "*,eDP-1";
    GAMESCOPE_DEFAULT_TOUCH_MODE = "4";
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    # Force Wayland for Qt/GTK in gamescope
    QT_QPA_PLATFORM = "wayland;xcb";
    GDK_BACKEND = "wayland,x11";
    # Disable CSD in gamescope
    GTK_CSD = "0";
  };

  # --- VOLUME KEYS ---
  systemd.user.services.volume-keys = {
    description = "Volume keys for Gaming Mode";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = lib.getExe volumeKeys;
      Restart = "always";
      RestartSec = 2;
    };
  };

  # --- FLATPAK GAMING APPS (complement the nixpkgs Steam install) ---
  services.flatpak.packages = lib.mkAfter [
    "com.heroicgameslauncher.hgl" # Heroic
  ];

  # --- STEAM HARDWARE (udev rules for controllers) ---
  hardware.steam-hardware.enable = true;

  # --- XWAYLAND SATELLITE (for gamescope) ---
  # mangohud provides mangoapp, which gamescope --mangoapp launches from PATH.
  environment.systemPackages = with pkgs; [
    xwayland-satellite
    mangohud
  ];
}
