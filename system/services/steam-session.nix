{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.steam-session;
  assets = ./steam-session;

  # User-facing switch command. Steam's Big Picture "Switch to Desktop" calls
  # `steamos-session-select <target>` on the legacy path, and it is also
  # available in PATH for manual use. The configured session names are
  # substituted so any desktop session can be used.
  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" (
    builtins.replaceStrings
      [ "@desktopSession@" "@gamingSession@" ]
      [ cfg.desktopSession cfg.gamingSession ]
      (builtins.readFile "${assets}/steamos-session-select.sh")
  );

  # Privileged helper, executed by steamos-session-select@<target>.service.
  sessionSwitch = pkgs.writeShellScript "steam-session-switch" (
    builtins.readFile "${assets}/session-switch.sh"
  );

  # ExecStartPre for display-manager: writes the SDDM autologin override.
  sddmSessionConf = pkgs.writeShellScript "steam-session-sddm-conf" (
    builtins.readFile "${assets}/sddm-session-conf.sh"
  );

  # Minimal com.steampowered.SteamOSManager1 implementation. Host-specific
  # values are substituted at build time so the systemd unit and the D-Bus
  # activation files always agree.
  steamosManagerStub =
    pkgs.writers.writePython3 "steamos-manager-stub"
      {
        libraries = with pkgs.python3Packages; [
          dbus-python
          pygobject3
          pywayland
        ];
        flakeIgnore = [ "E501" ];
        doCheck = false;
      }
      (
        builtins.replaceStrings
          [ "@desktopSession@" "@deviceModel@" "@deviceVariant@" ]
          [ cfg.desktopSession cfg.deviceModel cfg.deviceVariant ]
          (builtins.readFile "${assets}/steamos-manager-stub.py")
      );

  # Only the graphical user may call the privileged root service.
  steamosManagerStubDbusPolicy = pkgs.writeText "com.steampowered.SteamOSManager1.conf" (
    builtins.replaceStrings [ "@user@" ] [ cfg.user ] (
      builtins.readFile "${assets}/com.steampowered.SteamOSManager1.conf"
    )
  );

  # D-Bus activation files, so a call works even if the daemon is not running.
  steamosManagerStubDbusService = pkgs.writeText "com.steampowered.SteamOSManager1.service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub}
    User=root
    SystemdService=steamos-manager-stub.service
  '';

  # Same name on the *session* bus, which is where steamos-manager's user
  # instance lives on SteamOS.
  steamosManagerStubSessionService = pkgs.writeText "com.steampowered.SteamOSManager1.session-service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub} --session
  '';

  steamosManagerStubDbus = pkgs.runCommand "steamos-manager-stub-dbus" { } ''
    install -Dm644 ${steamosManagerStubDbusPolicy} \
      "$out/share/dbus-1/system.d/com.steampowered.SteamOSManager1.conf"
    install -Dm644 ${steamosManagerStubDbusService} \
      "$out/share/dbus-1/system-services/com.steampowered.SteamOSManager1.service"
    install -Dm644 ${steamosManagerStubSessionService} \
      "$out/share/dbus-1/services/com.steampowered.SteamOSManager1.service"
  '';
  # Night mode shader for gamescope (installed at runtime to avoid rebuilding gamescope)
  nightModeShader = pkgs.writeText "night-mode.fx" (builtins.readFile "${assets}/night-mode.fx");

  # systemd oneshot service to install the shader into gamescope's reshade directory
  # gamescope looks in $HOME/.local/share/gamescope/reshade/Shaders/ first (user-writable)
  # Use absolute path since $HOME is not set in systemd user services
  nightModeShaderInstall = pkgs.writeShellScriptBin "install-night-mode-shader" ''
    mkdir -p /home/${cfg.user}/.local/share/gamescope/reshade/Shaders
    cp ${nightModeShader} /home/${cfg.user}/.local/share/gamescope/reshade/Shaders/night-mode.fx
  '';

in
{
  options.services.steam-session = {
    enable = lib.mkEnableOption "switching between a Gaming Mode and a Desktop Mode session";

    user = lib.mkOption {
      type = lib.types.str;
      description = "User that owns the graphical session.";
    };

    gamingSession = lib.mkOption {
      type = lib.types.str;
      default = "steam";
      description = ''
        Display-manager session name used for Gaming Mode, without the
        {file}`.desktop` suffix.
      '';
    };

    desktopSession = lib.mkOption {
      type = lib.types.str;
      default = "plasma";
      description = ''
        Display-manager session name used for Desktop Mode, without the
        {file}`.desktop` suffix.
      '';
    };

    deviceModel = lib.mkOption {
      type = lib.types.str;
      default = "unknown";
      description = "Device model reported through SteamOSManager1.Manager2.";
    };

    deviceVariant = lib.mkOption {
      type = lib.types.str;
      default = "unknown";
      description = "Device variant reported through SteamOSManager1.Manager2.";
    };
  };

  config = lib.mkIf cfg.enable {
    # --- DISPLAY MANAGER (SDDM, invisible thanks to autologin) ---
    services.displayManager = {
      enable = true;
      # Gaming Mode is the boot default; /run/steam-session only exists while
      # switching, and /run is cleared on reboot.
      defaultSession = cfg.gamingSession;

      autoLogin = {
        enable = true;
        user = cfg.user;
      };

      sddm = {
        enable = true;
        autoLogin = {
          # Re-login automatically when a session ends. This is what makes the
          # switch seamless (no greeter, no virtual keyboard needed).
          relogin = true;
        };
      };
    };

    # Rewrite the autologin session on every display-manager start, based on
    # /run/steam-session (written by the switch helper).
    systemd.services.display-manager = {
      path = lib.mkBefore [
        pkgs.coreutils
        pkgs.util-linux
      ];
      serviceConfig.ExecStartPre = lib.mkBefore [
        "-${sddmSessionConf} ${cfg.desktopSession} ${cfg.gamingSession} ${cfg.user}"
      ];
    };

    # --- PRIVILEGED SESSION SWITCH ---
    # `systemctl start steamos-session-select@desktop.service` (allowed for the
    # user by the polkit rule below) ends the current session and restarts SDDM
    # into the requested one.
    systemd.services."steamos-session-select@" = {
      description = "Switch graphical session to %i";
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
        ExecStart = "${sessionSwitch} %i ${sddmSessionConf} ${cfg.desktopSession} ${cfg.gamingSession} ${cfg.user}";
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
        if (subject.user == "${cfg.user}" &&
            (unit == "steamos-session-select@desktop.service" ||
             unit == "steamos-session-select@gaming.service" ||
             unit == "display-manager.service")) {
          return polkit.Result.YES;
        }
      });

      // Allow user to switch power profiles (used by SteamOSManager1.PerformanceProfile1)
      polkit.addRule(function(action, subject) {
        if (action.id == "org.freedesktop.UPower.PowerProfiles.switch-profile" ||
            action.id == "org.freedesktop.UPower.PowerProfiles.hold-profile" ||
            action.id == "org.freedesktop.UPower.PowerProfiles.configure-action" ||
            action.id == "org.freedesktop.UPower.PowerProfiles.configure-battery-aware") {
          if (subject.user == "${cfg.user}") {
            return polkit.Result.YES;
          }
        }
      });
    '';

    # --- STEAMOS MANAGER D-BUS STUB (Steam "Switch to Desktop" button + power profiles) ---
    services.dbus.packages = [ steamosManagerStubDbus ];

    # Install night mode shader at runtime (avoids rebuilding gamescope from source)
    # Runs as user service to write to $HOME/.local/share/gamescope/reshade/Shaders/
    systemd.user.services.install-night-mode-shader = {
      description = "Install night mode ReShade shader for gamescope";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${nightModeShaderInstall}";
        RemainAfterExit = true;
      };
    };

    # Also ensure the session binary is available for user bus activation
    environment.systemPackages = [ steamosSessionSelect ];

    systemd.services.steamos-manager-stub = {
      description = "Minimal SteamOSManager1 D-Bus service (session switching + power profiles)";
      wantedBy = [ "multi-user.target" ];
      after = [
        "dbus.service"
        "powerstation.service"
      ];
      requires = [ "dbus.service" ];
      path = [
        pkgs.systemd
        pkgs.coreutils
      ];
      serviceConfig = {
        ExecStart = "${steamosManagerStub}";
        Restart = "always";
        RestartSec = 1;
        Environment = "PYTHONUNBUFFERED=1";
      };
    };

    # User-session instance on the session bus, mirroring SteamOS's own
    # steamos-manager user service.
    systemd.user.services.steamos-manager-stub = {
      description = "Minimal SteamOSManager1 D-Bus service (session bus)";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = "${steamosManagerStub} --session";
        Restart = "always";
        RestartSec = 1;
        Environment = "PYTHONUNBUFFERED=1";
      };
    };
  };
}
