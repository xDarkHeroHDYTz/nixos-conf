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

  # Steam's Game Mode volume OSD reacts to the volume keys but its CEF audio
  # service only implements the actual change on SteamOS, so nothing happens
  # here. The EC reports the keys as ordinary keys on the AT keyboard, which
  # nothing grabs, so we can adjust the sink ourselves.
  # shortcut: the device is found by the AT keyboard's name and needs the user
  # in the "input" group; revisit if the EC ever moves the keys elsewhere.
  volumeKeys = pkgs.writeShellApplication {
    name = "volume-keys";
    runtimeInputs = with pkgs; [
      wireplumber
      coreutils
      procps
    ];
    text = ''
      dev=
      for name in /sys/class/input/event*/device/name; do
        if [ "$(< "$name")" = "AT Translated Set 2 keyboard" ]; then
          dev=/dev/input/$(basename "$(dirname "$(dirname "$name")")")
        fi
      done
      [ -n "$dev" ] || { echo "no AT keyboard found" >&2; exit 1; }

      # steam-gamescope is the Gaming Mode session script; in Desktop Mode
      # Plasma already handles these keys.
      in_gaming_mode() { pgrep -x steam-gamescope > /dev/null; }

      step() {
        case $1 in
          115) wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
          114) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
        esac
      }

      # od keeps the 24-byte input_event structs aligned and line buffering
      # makes each one readable on its own, so the read timeout below doubles as
      # a "still held" tick. The EC sends one press and one release only, hence
      # the software ramp instead of relying on kernel autorepeat.
      exec 3< <(stdbuf -oL od -An -v -tu1 -w24 < "$dev")

      held=0
      delay=3600 # effectively blocking; shortened only while a key is held
      while :; do
        if IFS= read -r -t "$delay" -u 3 row; then
          read -r -a f <<< "$row"
          [ "''${#f[@]}" -eq 24 ] || continue
          [ $(( f[16] + f[17] * 256 )) -eq 1 ] || continue # EV_KEY
          code=$(( f[18] + f[19] * 256 ))
          if [ "''${f[20]}" -eq 0 ]; then # release
            held=0
            delay=3600
            continue
          fi
          case $code in
            113 | 114 | 115) in_gaming_mode || continue ;;
            *) continue ;;
          esac
          if [ "$code" -eq 113 ]; then
            wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
            continue
          fi
          held=$code
          delay=0.15
          step "$code"
        else
          rc=$?
          [ "$rc" -gt 128 ] || break # EOF: device gone, systemd restarts us
          if [ "$held" -ne 0 ] && in_gaming_mode; then
            step "$held"
          else
            held=0
            delay=3600
          fi
        fi
      done
    '';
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
        protonup-qt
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
    "com.valvesoftware.Steam" # Flatpak Steam (alternative)
    "net.davidotek.pupgui2" # ProtonUp-Qt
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
