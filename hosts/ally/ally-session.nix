{ pkgs, lib, config, ... }:

let
  # User-facing switch command. Steam's "Switch to Desktop" button calls
  # `steamos-session-select <target>` (confirmed in steamui.so), and it is also
  # available in PATH for manual use.
  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" (
    builtins.readFile ./steamos-session-select.sh
  );

  # Privileged helper, executed by steamos-session-select@<target>.service.
  allySessionSwitch = pkgs.writeShellScript "ally-session-switch" (
    builtins.readFile ./ally-session-switch.sh
  );

  # ExecStartPre for display-manager: writes the SDDM autologin override.
  allySddmSessionConf = pkgs.writeShellScript "ally-sddm-session-conf" (
    builtins.readFile ./ally-sddm-session-conf.sh
  );
in
{
  # --- DISPLAY MANAGER (SDDM, invisible thanks to autologin) ---
  services.displayManager = {
    enable = true;
    # Base default: Steam Gaming Mode (Gamescope)
    defaultSession = "steam";

    sddm = {
      enable = lib.mkForce true;

      autoLogin = {
        enable = true;
        user = "lisandro";
        # Re-login automatically when a session ends. This is what makes the
        # session switch seamless (no greeter, no virtual keyboard needed).
        relogin = true;
      };

      # Virtual keyboard for the greeter, just in case it is ever shown.
      extraPackages = with pkgs; [ kdePackages.qtvirtualkeyboard ];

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
  };

  # Disable greetd (using SDDM instead)
  services.greetd.enable = lib.mkForce false;

  # Rewrite the autologin session on every display-manager start, based on
  # /run/ally-session (written by the switch helper, cleared on reboot).
  systemd.services.display-manager = {
    path = lib.mkBefore [
      pkgs.coreutils
      pkgs.util-linux
    ];
    serviceConfig.ExecStartPre = lib.mkBefore [
      "-${allySddmSessionConf}"
    ];
  };

  # --- PRIVILEGED SESSION SWITCH ---
  # `systemctl start steamos-session-select@desktop.service` (allowed for the
  # user by the polkit rule below) ends the current session and restarts SDDM
  # into the requested one.
  systemd.services."steamos-session-select@" = {
    description = "Switch graphical session to %i (Ally)";
    path = with pkgs; [
      coreutils
      systemd
      procps
      gawk
      util-linux
      gnugrep
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${allySessionSwitch} %i ${allySddmSessionConf}";
      TimeoutStartSec = "120s";
    };
  };

  # Let the user (and therefore Steam, which runs as the user) trigger the
  # switch and recover from a stuck display manager without a password.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id != "org.freedesktop.systemd1.manage-units")
        return;
      var unit = action.lookup("unit");
      if (!unit)
        return;
      if (subject.user == "lisandro" &&
          (unit == "steamos-session-select@desktop.service" ||
           unit == "steamos-session-select@gaming.service" ||
           unit == "display-manager.service")) {
        return polkit.Result.YES;
      }
    });
  '';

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
    # Touchscreen / virtual keyboard (Plasma's built-in input method)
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
    # Session switching (Steam "Switch to Desktop")
    steamosSessionSelect
    # Desktop shortcut to go back to Gaming Mode without a terminal
    (makeDesktopItem {
      name = "return-to-gaming-mode";
      desktopName = "Return to Gaming Mode";
      comment = "Close the desktop session and boot back into Steam Gaming Mode";
      exec = "steamos-session-select gaming";
      icon = "steam";
      type = "Application";
      categories = [ "System" ];
    })
  ];

  # --- VIRTUAL KEYBOARD ---
  # Plasma 6 shows its built-in virtual keyboard (plasma-keyboard) through
  # KWin's input-method protocol when a text field gets focus. This is the
  # supported Wayland path on Plasma; Maliit is not used (its standalone
  # server binary no longer exists in current nixpkgs and it conflicts with
  # KWin's input method).

  # --- INPUT DEVICES ---
  # HHD (services.handheld-daemon, see ally-power.nix) owns the controller and
  # TDP integration. InputPlumber must stay disabled: running both makes them
  # fight over the same hidraw devices.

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
