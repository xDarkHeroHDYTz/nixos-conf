{
  config,
  pkgs,
  lib,
  ...
}:

let
  homeFile = ./lisandro.nix;
  usuario = lib.removeSuffix ".nix" (baseNameOf homeFile);

  # Módulo ACPI call para ASUS WMI (control de TDP/ventilador)
  acpiCallPkg = pkgs.linuxPackages_cachyos.acpi_call;

  # El driver rog_ally de upstream solo acepta el driver out-of-tree
  # asus_rog_ally / asus_ally_hid y abre la interfaz de rumble solo en modelos
  # con gatillos hápticos. El hid-asus mainline enlaza la Ally como "asus", y la
  # Ally X (RC72LA) tiene motores de rumble sin motores en los gatillos, así que
  # ninguna de las dos comprobaciones pasa.
  # shortcut: quitar el parche cuando InputPlumber acepte el hid-asus mainline y
  # abra la interfaz 05 en todos los modelos ROG Ally.
  inputplumber = pkgs.inputplumber.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./inputplumber/rog-ally-rumble.patch ];
  });
in
{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
    ./gaming.nix
    ./theme.nix

    # Núcleo
    ../../system/core/boot.nix
    ../../system/core/packages.nix

    # Escritorio: Plasma 6 para handheld con pantalla táctil
    ../../system/desktop/plasma.nix

    # Gestor de sesión
    ../../system/greeter/sddm.nix

    # Hardware
    ../../system/hardware/bluetooth.nix
    ../../system/hardware/network-hardened.nix
    # ../../system/hardware/nuphy.nix

    # Servicios
    ../../system/services/audio.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/core/nix.nix
    # ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/steam-session.nix
    ../../system/services/stylix.nix
    ../../system/services/system.nix
    # ../../system/services/virtualization.nix
  ];

  # Usuario principal (derivado del nombre del archivo home: lisandro.nix -> lisandro)
  system.primaryUser = usuario;

  # Gaming Mode al arrancar; Desktop Mode desde el botón de Steam Big Picture y
  # de vuelta con el icono "Return to Gaming Mode".
  services.steam-session = {
    enable = true;
    user = config.system.primaryUser;
    gamingSession = "steam";
    desktopSession = "plasma";
    deviceModel = "ROG Ally X";
    deviceVariant = "RC72LA";
  };

  # --- IDENTIDAD, RED Y LOCALIZACIÓN ---
  networking = {
    hostName = "ally";
    networkmanager.enable = true;
    firewall.enable = true;
    # El Ally X no tiene módem WWAN.
    modemmanager.enable = false;
  };

  time.timeZone = "America/Argentina/Buenos_Aires";
  i18n.defaultLocale = "es_AR.UTF-8";

  # --- CONSOLA / INITRD ---
  # Teclado en initrd para contraseña LUKS (latam)
  console = {
    keyMap = "la-latin1";
    earlySetup = true;
  };

  # --- MEMORIA Y ALMACENAMIENTO ---
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 50;
  };

  services.fstrim.enable = true;

  # --- GRÁFICOS (AMD RDNA 3) ---
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vulkan-loader
      libva
    ];
  };

  # --- KERNEL Y SYSCTL ---
  boot.kernelParams = [
    "mem_sleep_default=deep"
    "amd_pstate=active"
    "amdgpu.dcdebugmask=0x10"
    "amdgpu.vm_fragment_size=9"
    # Control de brillo para GPU AMD
    "amdgpu.backlight=0"
    "video.use_native_backlight=1"
  ];

  boot.kernel.sysctl = {
    # Reduce la frecuencia de writeback en batería
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.laptop_mode" = 5;
    # Mejor suspend/resume
    "kernel.printk" = "3 3 3 3";
  };

  # --- BRILLO ---
  # brightnessctl para control por CLI/DBus; el usuario va en el grupo video
  # para /sys/class/backlight
  environment.systemPackages = with pkgs; [ brightnessctl ];

  # Regla udev para permisos de brillo (prioridad alta para sobrescribir
  # systemd-backlight)
  services.udev.extraRules = ''
    # Backlight de la GPU AMD
    SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl*", \
      MODE="0664", GROUP="video", TAG+="uaccess"
    # Backlight ACPI de video (fallback)
    SUBSYSTEM=="backlight", KERNEL=="acpi_video*", \
      MODE="0664", GROUP="video", TAG+="uaccess"
  '';

  # Drop-in de systemd-backlight para conservar permisos
  systemd.services."systemd-backlight@" = {
    serviceConfig = {
      ExecStartPre = "/bin/sh -c 'chmod 0664 /sys/class/backlight/amdgpu_bl*/brightness /sys/class/backlight/amdgpu_bl*/max_brightness 2>/dev/null || true; chown root:video /sys/class/backlight/amdgpu_bl*/brightness /sys/class/backlight/amdgpu_bl*/max_brightness 2>/dev/null || true'";
    };
  };

  # --- MÓDULOS DE ARRANQUE ---
  boot.kernelModules = [
    "acpi_call"
    # Requerido por la fuente iio de InputPlumber para la IMU bmi323 (giroscopio).
    "industrialio-configfs"
    "iio-trig-hrtimer"
    # El controlador emulado (target deck-uhid) necesita /dev/uhid.
    "uhid"
  ];
  boot.extraModulePackages = [ acpiCallPkg ];

  # --- INPUT PLUMBER (enrutado/remap de entrada) ---
  services.inputplumber = {
    enable = true;
    package = inputplumber;
  };

  # Configura los targets de InputPlumber al arrancar.
  # session-switch.sh solo lo hace durante cambios de sesión, no en el boot.
  # Al reiniciar desde desktop mode, InputPlumber inicia sin targets gaming y
  # Steam no reconoce el mando (deck-uhid) en modo gaming.
  systemd.services.inputplumber-gaming-targets = {
    description = "Configura targets de InputPlumber para el modo de arranque";
    wantedBy = [ "display-manager.service" ];
    after = [ "inputplumber.service" ];
    requires = [ "inputplumber.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash ${./inputplumber-gaming-targets.sh}";
      RemainAfterExit = "yes";
    };
  };

  # InputPlumber oculta los dispositivos fuente capturados con setfacl; sin acl
  # en el PATH del servicio no puede ocultarlos.
  systemd.services.inputplumber.path = [ pkgs.acl ];

  # Deshabilita el perfil stock 50-rog_ally_x.yaml (expone xbox-elite y duplica el mando).
  # Se carga antes que el stock (/etc vs /usr/share) e ignora todos los source devices.
  environment.etc."inputplumber/devices.d/50-rog-ally-x.yaml".source =
    ./inputplumber/50-rog-ally-x.yaml;

  # Perfil custom: expone solo deck-uhid (Legion Go S) para Steam.
  environment.etc."inputplumber/devices.d/40-rog-ally-x.yaml".source =
    ./inputplumber/40-rog-ally-x.yaml;

  # Steam aplica el layout de Legion Go S al PID emulado; este mapa reenvía
  # cada botón físico al bit HID que Steam muestra con ese nombre.
  environment.etc."inputplumber/capability_maps.d/ally-gos-layout.yaml".source =
    ./inputplumber/ally-gos-layout.yaml;

  # Mapa V2 a nivel de source evdev: el botón X emite BTN_C, que InputPlumber
  # ignora, y debe convertirse en West para el layout de Legion Go S.
  environment.etc."inputplumber/capability_maps.d/ally-gos-evdev.yaml".source =
    ./inputplumber/ally-gos-evdev.yaml;

  # --- POWERSTATION ---
  services.powerstation = {
    enable = true;
    package = pkgs.powerstation;
  };

  # --- POWER PROFILES DAEMON ---
  services.power-profiles-daemon = {
    enable = true;
  };

  # Desactiva servicios en conflicto
  services.tlp.enable = lib.mkForce false;
  services.thermald.enable = lib.mkForce false;
  services.auto-epp.enable = lib.mkForce false;
  services.handheld-daemon.enable = lib.mkForce false;

  # --- UPOWER ---
  services.upower.enable = true;

  # --- LOGIND: power button → suspend ---
  services.logind = {
    settings.Login = {
      HandlePowerKey = "suspend";
      HandlePowerKeyLongPress = "poweroff";
      IdleAction = "suspend";
      IdleActionSec = "30min";
    };
  };

  # --- CPU / P-STATE ---
  # amd_pstate=active se define en los kernel params de arriba. PowerStation
  # maneja TDP/ventilador vía ASUS WMI; PPD expone los perfiles a Steam.

  # --- OPTIMIZACIÓN DE BATERÍA / SUSPEND ---
  powerManagement = {
    # Guarda el autosuspend actual antes de forzar el sueño de los dispositivos,
    # para que resume lo restaure en vez de dejar todo USB encendido.
    powerDownCommands = ''
      : > /run/usb-power-control.state
      for dev in /sys/bus/usb/devices/*/power/control; do
        [ -e "$dev" ] || continue
        printf '%s %s\n' "$dev" "$(cat "$dev")" >> /run/usb-power-control.state
        echo auto > "$dev" 2>/dev/null || true
      done
      for dev in /sys/class/net/wl*; do
        [ -e "$dev" ] || continue
        ${pkgs.iw}/bin/iw dev "''${dev##*/}" set power_save on || true
      done
    '';
    resumeCommands = ''
      if [ -r /run/usb-power-control.state ]; then
        while read -r dev value; do
          [ -e "$dev" ] && echo "$value" > "$dev" 2>/dev/null || true
        done < /run/usb-power-control.state
      fi
    '';
  };

  # --- USUARIOS Y HOME MANAGER ---
  users.users.${usuario} = {
    isNormalUser = true;
    description = "Lisandro Julian Roldán Barbato";
    extraGroups = [
      "wheel"
      "networkmanager"
      "kvm"
      "render"
      "video"
      "audio"
      "gamemode"
      "i2c"
      "input"
    ];
  };

  home-manager.users.${usuario} = import homeFile;

  system.stateVersion = "26.05";
}
