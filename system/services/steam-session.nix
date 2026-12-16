{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.steam-session;
  assets = ./steam-session;

  # Comando de cambio para el usuario. El "Switch to Desktop" de Steam Big Picture
  # llama a `steamos-session-select <target>` en el camino legacy, y también
  # está disponible en PATH para uso manual. Los nombres de sesión configurados
  # se sustituyen para poder usar cualquier sesión de escritorio.
  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" (
    builtins.replaceStrings
      [ "@desktopSession@" "@gamingSession@" ]
      [ cfg.desktopSession cfg.gamingSession ]
      (builtins.readFile "${assets}/steamos-session-select.sh")
  );

  # Ayudante privilegiado, ejecutado por steamos-session-select@<target>.service.
  sessionSwitch = pkgs.writeShellScript "steam-session-switch" (
    builtins.readFile "${assets}/session-switch.sh"
  );

  # ExecStartPre de display-manager: escribe el override de autologin de SDDM.
  sddmSessionConf = pkgs.writeShellScript "steam-session-sddm-conf" (
    builtins.readFile "${assets}/sddm-session-conf.sh"
  );

  # Implementación mínima de com.steampowered.SteamOSManager1. Los valores del
  # host se sustituyen en tiempo de compilación para que la unit de systemd y los archivos
  # de activación D-Bus siempre coincidan.
  steamosManagerStub =
    pkgs.writers.writePython3 "steamos-manager-stub"
      {
        libraries = with pkgs.python3Packages; [
          dbus-python
          pygobject3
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

  # Solo el usuario gráfico puede llamar al servicio privilegiado de root.
  steamosManagerStubDbusPolicy = pkgs.writeText "com.steampowered.SteamOSManager1.conf" (
    builtins.replaceStrings [ "@user@" ] [ cfg.user ] (
      builtins.readFile "${assets}/com.steampowered.SteamOSManager1.conf"
    )
  );

  # Archivos de activación D-Bus, para que una llamada funcione aunque el daemon no esté corriendo.
  steamosManagerStubDbusService = pkgs.writeText "com.steampowered.SteamOSManager1.service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub}
    User=root
    SystemdService=steamos-manager-stub.service
  '';

  # Mismo nombre en el bus *de sesión*, que es donde vive la instancia de usuario
  # de steamos-manager en SteamOS.
  steamosManagerStubSessionService = pkgs.writeText "com.steampowered.SteamOSManager1.session-service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub} --session
    SystemdService=steamos-manager-stub.service
  '';

  steamosManagerStubDbus = pkgs.runCommand "steamos-manager-stub-dbus" { } ''
    install -Dm644 ${steamosManagerStubDbusPolicy} \
      "$out/share/dbus-1/system.d/com.steampowered.SteamOSManager1.conf"
    install -Dm644 ${steamosManagerStubDbusService} \
      "$out/share/dbus-1/system-services/com.steampowered.SteamOSManager1.service"
    install -Dm644 ${steamosManagerStubSessionService} \
      "$out/share/dbus-1/services/com.steampowered.SteamOSManager1.service"
    install -Dm644 ${assets}/com.steampowered.SteamOSManager1.policy \
      "$out/share/polkit-1/actions/com.steampowered.SteamOSManager1.policy"
  '';
  # Shader ReShade neutro; el bridge de abajo le pasa el atom de modo nocturno
  # de Steam y setea uniforms vía el protocolo Wayland gamescope_reshade.
  nightModeShader = pkgs.writeText "night-mode.fx" (builtins.readFile "${assets}/night-mode.fx");

  # Lee GAMESCOPE_COLOR_NIGHT_MODE y controla el shader ReShade vía el
  # protocolo Wayland gamescope_reshade, porque el LUT nativo de modo nocturno
  # de gamescope necesita propiedades de color de plano AMD que este kernel no expone.
  nightModeBridge = pkgs.stdenv.mkDerivation {
    pname = "gamescope-night-mode-bridge";
    version = "1.0";
    src = assets;
    nativeBuildInputs = with pkgs; [
      pkg-config
      wayland-scanner
    ];
    buildInputs = with pkgs; [
      libX11
      wayland
    ];
    buildPhase = ''
      runHook preBuild
      wayland-scanner client-header gamescope-reshade.xml \
        gamescope-reshade-client-protocol.h
      wayland-scanner private-code gamescope-reshade.xml \
        gamescope-reshade-protocol.c
      $CC -O2 -Wall -o night-mode-bridge \
        night-mode-bridge.c gamescope-reshade-protocol.c \
        $(pkg-config --cflags --libs wayland-client x11)
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      install -Dm755 night-mode-bridge $out/bin/night-mode-bridge
      runHook postInstall
    '';
  };

in
{
  options.services.steam-session = {
    enable = lib.mkEnableOption "cambio entre una sesión de Gaming Mode y Desktop Mode";

    user = lib.mkOption {
      type = lib.types.str;
      description = "Usuario dueño de la sesión gráfica.";
    };

    gamingSession = lib.mkOption {
      type = lib.types.str;
      default = "steam";
      description = ''
        Nombre de la sesión del display manager para Gaming Mode, sin el sufijo
        {file}`.desktop`.
      '';
    };

    desktopSession = lib.mkOption {
      type = lib.types.str;
      default = "plasma";
      description = ''
        Nombre de la sesión del display manager para Desktop Mode, sin el sufijo
        {file}`.desktop`.
      '';
    };

    deviceModel = lib.mkOption {
      type = lib.types.str;
      default = "unknown";
      description = "Modelo del dispositivo reportado por SteamOSManager1.Manager2.";
    };

    deviceVariant = lib.mkOption {
      type = lib.types.str;
      default = "unknown";
      description = "Variante del dispositivo reportada por SteamOSManager1.Manager2.";
    };
  };

  config = lib.mkIf cfg.enable {
    # --- DISPLAY MANAGER (SDDM, invisible gracias al autologin) ---
    services.displayManager = {
      enable = true;
      # Gaming Mode es el predeterminado de arranque; /run/steam-session solo existe
      # durante un cambio, y /run se limpia al reiniciar.
      defaultSession = cfg.gamingSession;

      autoLogin = {
        enable = true;
        inherit (cfg) user;
      };

      sddm = {
        enable = true;
        autoLogin = {
          # Re-loguea automáticamente si el usuario cierra la sesión manualmente.
          # El cambio Gaming/Desktop explícito maneja el display manager aparte.
          relogin = true;
        };
      };
    };

    # Reescribe la sesión de autologin en cada arranque del display manager, según
    # /run/steam-session (escrito por el helper de cambio).
    systemd.services.display-manager = {
      path = lib.mkBefore [
        pkgs.coreutils
        pkgs.util-linux
      ];
      serviceConfig.ExecStartPre = lib.mkBefore [
        "-${sddmSessionConf} ${cfg.desktopSession} ${cfg.gamingSession} ${cfg.user}"
      ];
    };

    # --- CAMBIO DE SESIÓN PRIVILEGIADO ---
    # `systemctl start steamos-session-select@desktop.service` (permitido al usuario
    # por la regla polkit de abajo) termina la sesión actual y reinicia SDDM en la
    # sesión pedida.
    systemd.services."steamos-session-select@" = {
      description = "Cambia la sesión gráfica a %i";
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

    # Permite al usuario (y por lo tanto a Steam) disparar el cambio de sesión
    # sin contraseña. Solo las units específicas de steamos-session-select.
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id != "org.freedesktop.systemd1.manage-units")
          return;
        var unit = action.lookup("unit");
        if (!unit)
          return;
        if (action.lookup("verb") != "start")
          return;
        if (subject.user == "${cfg.user}" &&
            (unit == "steamos-session-select@desktop.service" ||
             unit == "steamos-session-select@gaming.service")) {
          return polkit.Result.YES;
        }
      });

      // Permite al usuario cambiar perfiles de energía (usado por SteamOSManager1.PerformanceProfile1)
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

      // Permite al usuario escribir el límite de carga de batería (SteamOSManager1.BatteryChargeLimit1.SetMaxChargeLevel)
      polkit.addRule(function(action, subject) {
        if (action.id == "com.steampowered.SteamOSManager1.BatteryChargeLimit1.SetMaxChargeLevel") {
          if (subject.user == "${cfg.user}") {
            return polkit.Result.YES;
          }
        }
      });

      // Permite al usuario cambiar perfiles de color/temperatura (SteamOSManager1.Display1.SetColorProfile, SetColorTemperature)
      polkit.addRule(function(action, subject) {
        if (action.id == "com.steampowered.SteamOSManager1.Display1.SetColorProfile" ||
            action.id == "com.steampowered.SteamOSManager1.Display1.SetColorTemperature") {
          if (subject.user == "${cfg.user}") {
            return polkit.Result.YES;
          }
        }
      });

      // Permite al usuario cambiar perfiles de energía (SteamOSManager1.PerformanceProfile1.SetPerformanceProfile)
      polkit.addRule(function(action, subject) {
        if (action.id == "com.steampowered.SteamOSManager1.PerformanceProfile1.SetPerformanceProfile") {
          if (subject.user == "${cfg.user}") {
            return polkit.Result.YES;
          }
        }
      });
    '';

    # --- STUB D-BUS DE STEAMOS MANAGER (botón "Switch to Desktop" de Steam + perfiles de energía) ---
    services.dbus.packages = [ steamosManagerStubDbus ];

    # Coloca el shader donde gamescope busca los efectos ReShade.
    systemd.tmpfiles.rules = [
      "d /home/${cfg.user}/.local/share/gamescope/reshade/Shaders 0755 ${cfg.user} ${
        config.users.users.${cfg.user}.group
      } -"
      "L+ /home/${cfg.user}/.local/share/gamescope/reshade/Shaders/night-mode.fx - - - - ${nightModeShader}"
    ];

    # Asegura que el binario de sesión esté disponible para la activación del bus de usuario
    # steamosManagerStubDbus instala la acción polkit; el perfil la publica en
    # /run/current-system/sw/share/polkit-1/actions.
    environment.systemPackages = [
      steamosSessionSelect
      steamosManagerStubDbus
    ];

    systemd.services.steamos-manager-stub = {
      description = "Servicio D-Bus mínimo de SteamOSManager1 (cambio de sesión + perfiles de energía)";
      wantedBy = [ "multi-user.target" ];
      after = [
        "dbus.service"
        "powerstation.service"
      ];
      requires = [ "dbus.service" ];
      path = [
        pkgs.systemd
        pkgs.coreutils
        pkgs.polkit # pkcheck para autorizar métodos privilegiados
      ];
      serviceConfig = {
        ExecStart = "${steamosManagerStub}";
        Restart = "always";
        RestartSec = 1;
        Environment = "PYTHONUNBUFFERED=1";
      };
    };

    # Instancia de sesión de usuario en el bus de sesión, igual al servicio de
    # usuario steamos-manager de SteamOS.
    systemd.user.services.steamos-manager-stub = {
      description = "Servicio D-Bus mínimo de SteamOSManager1 (bus de sesión)";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = "${steamosManagerStub} --session";
        Restart = "always";
        RestartSec = 1;
        Environment = "PYTHONUNBUFFERED=1";
      };
    };

    systemd.user.services.night-mode-bridge = {
      description = "Genera el shader de modo nocturno de gamescope desde el slider de Steam";
      wantedBy = [ "default.target" ];
      # Solo tiene sentido dentro de la sesión de Gamescope; en Plasma no hay
      # shader que generar. Espera hasta 30 s a que gamescope arranque; si no
      # aparece, la unidad se salta sin fallar.
      serviceConfig = {
        ExecStart = "${nightModeBridge}/bin/night-mode-bridge";
        ExecCondition = "${pkgs.coreutils}/bin/timeout 30 ${pkgs.bash}/bin/bash -c 'until ${pkgs.procps}/bin/pgrep -x \"gamescope|gamescope-wl\" >/dev/null; do sleep 1; done'";
        Restart = "always";
        RestartSec = 2;
      };
      environment = {
        DISPLAY = ":0";
      };
    };
  };
}
