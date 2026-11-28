{ pkgs, lib, config, ... }:

let
  # steamos-session-select - script compatible con Steam Big Picture
  steamosSessionSelectScript = pkgs.writeTextFile {
    name = "steamos-session-select.sh";
    text = ''
      #!/usr/bin/env bash
      set -euo pipefail

      TARGET="''${1:-}"
      USER="lisandro"

      log() {
        logger -t "steamos-session-select" "$1"
        echo "[$(date)] $1"
      }

      # Usar steamosctl si está disponible, sino fallback a systemctl
      if command -v steamosctl >/dev/null 2>&1; then
        HAS_STEAMOSCTL=1
      else
        HAS_STEAMOSCTL=0
      fi

      wait_for_drm_release() {
        local timeout=10
        local count=0
        while [[ $count -lt $timeout ]]; do
          if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -q gamescope; then
            return 0
          fi
          sleep 1
          count=$((count + 1))
        done
        log "WARNING: DRM still in use after $timeout seconds"
        return 1
      }

      switch_to_desktop() {
        log "Switching to Desktop Mode (Plasma)"

        # 1. Detener gamescope
        log "Stopping steam-gamescope.service..."
        systemctl --user stop steam-gamescope.service 2>/dev/null || true

        # 2. Matar procesos gamescope
        log "Killing remaining gamescope processes..."
        pkill -9 -f gamescope 2>/dev/null || true
        pkill -9 -f "steam.*-tenfoot" 2>/dev/null || true

        # 3. Esperar liberación DRM
        log "Waiting for DRM release..."
        wait_for_drm_release

        # 4. Limpiar procesos que retengan DRM
        pkill -9 -u "$USER" -f "kwin\|plasmashell\|gamescope" 2>/dev/null || true
        sleep 1

        # 5. Cambiar sesión por defecto a Plasma
        if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
          steamosctl set-default-desktop-session plasma.desktop 2>/dev/null || true
        fi

        # 6. Iniciar Plasma dentro de la misma sesión de usuario
        log "Starting Plasma session..."
        systemctl --user start plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true

        # 6. Guardar preferencia
        echo "plasma" > "/home/$USER/.config/ally-default-session"

        log "Desktop mode initiated - Plasma started within same session"
      }

      switch_to_gaming() {
        log "Switching to Gaming Mode (Steam Gamescope)"

        # Detener Plasma
        log "Stopping Plasma session..."
        systemctl --user stop plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
        pkill -9 -f "kwin_wayland\|plasmashell" 2>/dev/null || true

        # Esperar liberación DRM
        local timeout=10
        local count=0
        while [[ $count -lt 10 ]]; do
          if ! lsof /dev/dri/card1 /dev/dri/renderD128 2>/dev/null | grep -q kwin; then
            break
          fi
          sleep 1
          count=$((count + 1))
        done

        # Cambiar sesión por defecto a Gaming
        if [[ $HAS_STEAMOSCTL -eq 1 ]]; then
          steamosctl set-default-desktop-session steam.desktop 2>/dev/null || true
        fi

        # Iniciar gamescope
        log "Starting gamescope session..."
        systemctl --user start steam-gamescope.service 2>/dev/null || true
        echo "gamescope" > "/home/$USER/.config/ally-default-session"
      }

      case "$TARGET" in
        desktop)
          switch_to_desktop
          ;;
        gaming|gamescope)
          switch_to_gaming
          ;;
        *)
          echo "Usage: $0 <desktop|gaming|gamescope>"
          exit 1
          ;;
      esac
    ;
  '';
  };

  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" steamosSessionSelectScript;

  # Aliases
  steamosSessionSelectDesktop = pkgs.writeShellScriptBin "steamos-session-select-desktop" ''
    #!/usr/bin/env bash
    exec steamos-session-select desktop
  '';

  steamosSessionSelectGaming = pkgs.writeShellScriptBin "steamos-session-select-gaming" ''
    #!/usr/bin/env bash
    exec steamos-session-select gaming
  '';
in
{
  # --- DISPLAY MANAGER (SDDM for Plasma + session switching) ---
  services.displayManager = {
    enable = true;
    sddm = {
      enable = lib.mkForce true;
      autoLogin = {
        enable = true;
        user = "lisandro";
        relogin = false;
      };
      settings = {
        General = {
          InputMethod = "virtualkeyboard";
          DisplayServer = "wayland";
        };
        Theme = {
          Current = "breeze";
          CursorTheme = "breeze_cursors";
        };
        Wayland = {
          EnableHiDPI = true;
        };
        X11 = {
          EnableHiDPI = true;
        };
      };
    };
    # Default session: Steam Gaming Mode (Gamescope)
    defaultSession = "steam";
    # Gamescope/Steam session provided by steam-gamescope via programs.steam.gamescopeSession
    # Plasma session provided by services.desktopManager.plasma6
  };

  # Disable greetd (using SDDM instead)
  services.greetd.enable = lib.mkForce false;

  # --- PLASMA DESKTOP (Desktop Mode) ---
  services.desktopManager.plasma6 = {
    enable = true;
  };

  # Exclude unwanted default packages for a lighter handheld experience
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    # Multimedia not needed (using mpv, cliamp)
    elisa
    dragon
    gwenview
    okular
    # Terminal/Editor not needed (using ghostty, neovim)
    konsole
    kate
    # File manager (using nautilus)
    dolphin
    ark
    # Games
    kmahjongg
    kmines
    kpat
    ksudoku
    # Other
    krdc
    krfb
    konversation
    ktorrent
    khelpcenter
    plasma-browser-integration
  ];

  # Additional packages for Plasma Desktop Mode
  environment.systemPackages = with pkgs; [
    # Touchscreen / virtual keyboard
    maliit-keyboard
    kdePackages.plasma-keyboard
    kdePackages.qtvirtualkeyboard
    # Utilities
    kdePackages.konsole
    kdePackages.dolphin
    kdePackages.ark
    kdePackages.kate
    kdePackages.okular
    kdePackages.gwenview
    kdePackages.spectacle
    firefox
    kdePackages.plasma-nm
    kdePackages.plasma-pa
    kdePackages.plasma-systemmonitor
    kdePackages.kde-gtk-config
    kdePackages.kscreen
    kdePackages.kwallet-pam
    kdePackages.powerdevil
    # Session switching scripts (para Steam "Switch to Desktop")
    steamosSessionSelect
    steamosSessionSelectDesktop
    steamosSessionSelectGaming
  ];

  # --- GAMESCOPE SESSION SERVICE ---
  systemd.user.services.steam-gamescope = {
    description = "Steam Gaming Mode via Gamescope";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.gamescope}/bin/gamescope --steam -W 1920 -H 1080 -r 120 --adaptive-sync --default-touch-mode 4 --xwayland-count 2 --hide-cursor-delay 3000 --fade-out-duration 200 -- steam -tenfoot -pipewire-dmabuf";
      Restart = "on-failure";
      RestartSec = 5;
      Environment = "GAMESCOPE_PREFER_OUTPUT=*,eDP-1 GAMESCOPE_DEFAULT_TOUCH_MODE=4 SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS=0 QT_QPA_PLATFORM=wayland;xcb GDK_BACKEND=wayland,x11 GTK_CSD=0";
    };
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
  };

  # --- MALIIT KEYBOARD ---
  systemd.user.services.maliit-keyboard = {
    description = "Maliit Virtual Keyboard for Plasma";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.maliit-keyboard}/bin/maliit-server";
      Restart = "on-failure";
      Environment = "QT_IM_MODULE=maliit QT_QPA_PLATFORM=wayland KWIN_IM_SHOW_ALWAYS=1";
    };
    wantedBy = [ "plasma-plasmashell.service" ];
    after = [ "plasma-kwin_wayland.service" ];
  };

  # --- INPUTPLUMBER ---
  services.inputplumber = {
    enable = true;
    package = pkgs.inputplumber;
  };

  # --- VIRTUAL KEYBOARD ENV ---
  environment.variables = {
    KWIN_IM_SHOW_ALWAYS = "1";
    QT_IM_MODULE = "maliit";
    GTK_IM_MODULE = "maliit";
  };

  # --- DESKTOP PORTAL (Plasma + GTK) ---
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      kdePackages.xdg-desktop-portal-kde
      xdg-desktop-portal-gtk
    ];
  };

  # --- ENVIRONMENT FOR GAMESCOPE SESSION ---
  environment.sessionVariables = {
    # Gamescope session variables
    GAMESCOPE_PREFER_OUTPUT = "*,eDP-1";
    GAMESCOPE_DEFAULT_TOUCH_MODE = "4";
    SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "0";
    # Force Wayland for Qt/GTK in gamescope
    QT_QPA_PLATFORM = "wayland;xcb";
    GDK_BACKEND = "wayland,x11";
    # Disable CSD in gamescope
    GTK_CSD = "0";
  };
}