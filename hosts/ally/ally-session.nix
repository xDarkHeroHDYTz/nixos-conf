{
  pkgs,
  lib,
  config,
  ...
}:

let
  # Session switching script - called by Steam "Switch to Desktop" and Desktop "Return to Gaming Mode"
  sessionSwitchScript = pkgs.writeShellScriptBin "ally-session-switch" ''
    #!/usr/bin/env bash
    set -euo pipefail

    TARGET_SESSION="''${1:-}"
    TARGET_USER="lisandro"

    log() {
      logger -t "ally-session-switch" "''$1"
      echo "[''$(date)] ''$1"
    }

    if [[ -z "''$TARGET_SESSION" ]]; then
      echo "Usage: ''$0 <gaming|desktop>"
      exit 1
    fi

    case "''$TARGET_SESSION" in
      gaming)
        log "Switching to Gaming Mode (Steam Gamescope session)"
        # Stop Plasma session
        machinectl shell "''${TARGET_USER}@" -- systemctl --user stop plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
        # Start gamescope session via systemd user service
        machinectl shell "''${TARGET_USER}@" -- systemctl --user start steam-gamescope.service 2>/dev/null || true
        # Set default session for next boot
        echo "gamescope" > "/home/''${TARGET_USER}/.config/ally-default-session"
        ;;
      desktop)
        log "Switching to Desktop Mode (Plasma)"
        # Stop gamescope session
        machinectl shell "''${TARGET_USER}@" -- systemctl --user stop steam-gamescope.service 2>/dev/null || true
        # Start Plasma session
        machinectl shell "''${TARGET_USER}@" -- systemctl --user start plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
        # Set default session for next boot
        echo "plasma" > "/home/''${TARGET_USER}/.config/ally-default-session"
        ;;
      *)
        log "Unknown session: ''$TARGET_SESSION"
        exit 1
        ;;
    esac
  '';

  # Plasma auto-login configuration for SDDM
  plasmaAutoLogin = ''
    [Autologin]
    User=lisandro
    Session=plasma.desktop
    Relogin=false
  '';

  # SDDM theme configuration for touchscreen
  sddmTheme = pkgs.writeTextDir "etc/sddm.conf.d/ally.conf" ''
    [General]
    InputMethod=virtualkeyboard
    DisplayServer=wayland
    GreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell,QT_QPA_PLATFORM=wayland

    [Theme]
    Current=breeze
    CursorTheme=breeze_cursors

    [Wayland]
    EnableHiDPI=true
    SessionCommand=/usr/bin/startplasma-wayland

    [X11]
    EnableHiDPI=true
  '';

  # D-Bus policy for session switcher - create a package with the policy
  sessionSwitchDBusPolicy = pkgs.writeTextDir "etc/dbus-1/system.d/ally-session-switch.conf" ''
    <!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-BUS Bus Configuration 1.0//EN"
     "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
    <busconfig>
      <policy user="lisandro">
        <allow own="org.ally.SessionSwitch"/>
        <allow send_destination="org.ally.SessionSwitch"/>
      </policy>
    </busconfig>
  '';
# steamos-session-select - script que Steam llama para "Switch to Desktop"
  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" ''
    #!/usr/bin/env bash
    set -euo pipefail

    TARGET="''${1:-}"
    USER="lisandro"

    log() {
      logger -t "steamos-session-select" "''$1"
      echo "[''$(date)] ''$1"
    }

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
      
      # 1. Stop gamescope session
      log "Stopping steam-gamescope.service..."
      systemctl --user stop steam-gamescope.service 2>/dev/null || true
      
      # 2. Kill any remaining gamescope processes
      log "Killing remaining gamescope processes..."
      pkill -9 -f gamescope 2>/dev/null || true
      pkill -9 -f "steam.*-tenfoot" 2>/dev/null || true
      
      # 3. Wait for DRM to be released
      log "Waiting for DRM release..."
      wait_for_drm_release
      
      # 4. Terminate the graphical session to release DRM
      log "Terminating user sessions to release DRM..."
      loginctl terminate-user ''${USER} 2>/dev/null || true
      sleep 2
      
      # 4b. Also kill any remaining user processes that might hold DRM
      pkill -9 -u ''${USER} -f "kwin\|plasmashell\|gamescope" 2>/dev/null || true
      sleep 1
      
      # 5. Start Plasma session
      log "Starting Plasma session..."
      systemctl --user start plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
      
      # 6. Set default session for next boot
      echo "plasma" > "/home/''${USER}/.config/ally-default-session"
      
      # 7. Restart SDDM to show login screen with virtual keyboard
      log "Restarting SDDM to show login screen..."
      systemctl restart sddm 2>/dev/null || true
      
      log "Desktop mode initiated - SDDM login screen should appear with virtual keyboard"
    }

    switch_to_gaming() {
      log "Switching to Gaming Mode (Steam Gamescope)"
      
      # Stop Plasma session
      log "Stopping Plasma session..."
      systemctl --user stop plasma-kwin_wayland.service plasma-plasmashell.service 2>/dev/null || true
      pkill -9 -f "kwin_wayland\|plasmashell" 2>/dev/null || true
      sleep 1
      
      # Wait for DRM release
      wait_for_drm_release
      
      # Start gamescope session
      log "Starting gamescope session..."
      systemctl --user start steam-gamescope.service 2>/dev/null || true
      echo "gamescope" > "/home/''${USER}/.config/ally-default-session"
    }

    case "''$TARGET" in
      desktop)
        switch_to_desktop
        ;;
      gaming|gamescope)
        switch_to_gaming
        ;;
      *)
        echo "Usage: ''$0 <desktop|gaming|gamescope>"
        exit 1
        ;;
    esac
  '';

  # También crear alias para compatibilidad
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

  # Ensure Maliit keyboard starts on SDDM login screen
  systemd.user.services.maliit-keyboard-sddm = {
    description = "Maliit Keyboard for SDDM";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.maliit-keyboard}/bin/maliit-server";
      Restart = "on-failure";
      Environment = "QT_IM_MODULE=maliit QT_QPA_PLATFORM=wayland";
    };
    wantedBy = [ "graphical-session.target" ];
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

  # --- VIRTUAL KEYBOARD (Maliit) ---
  environment.variables = {
    # Force Maliit to show on touchscreen text input
    KWIN_IM_SHOW_ALWAYS = "1";
    QT_IM_MODULE = "maliit";
    GTK_IM_MODULE = "maliit";
  };

  # --- SESSION SWITCHING ---
  # Steam "Switch to Desktop" calls steam://longpowerpress or a custom URL
  # We provide a DBus-activated service for session switching
  systemd.user.services.steam-session-switch = {
    description = "Steam Session Switcher";
    serviceConfig = {
      Type = "dbus";
      BusName = "org.ally.SessionSwitch";
      ExecStart = "${sessionSwitchScript}/bin/ally-session-switch";
      Restart = "on-failure";
    };
  };

  # Servicio user para Steam Gaming Mode (Gamescope)
  # Este servicio es llamado por steamos-session-select para iniciar Gaming Mode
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

  services.dbus.packages = [
    sessionSwitchScript
    sessionSwitchDBusPolicy
  ];

  # --- ALIASES FOR USER ---
  programs.fish.shellInit = ''
    alias gaming-mode="ally-session-switch gaming"
    alias desktop-mode="ally-session-switch desktop"
  '';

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
