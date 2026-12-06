{
  pkgs,
  lib,
  inputs,
  ...
}:

let
  homeFile = ./lisandro.nix;
  usuario = lib.removeSuffix ".nix" (baseNameOf homeFile);

  # Linux 7.3 ejecuta el sondeo de módulos en un kthread con root vacío y el
  # driver NVIDIA no puede leer /sys/.../config; sin este re-sondeo, RTD3
  # queda deshabilitado (open-gpu-kernel-modules#1507).
  nvidiaRtd3Rebind = pkgs.writeShellScript "nvidia-rtd3-rebind" ''
    # udev carga nvidia con libkmod, que ignora las reglas `install` de
    # modprobe.d; por eso el re-sondeo va en un servicio.
    ${pkgs.systemd}/bin/udevadm settle --timeout=10 || true

    if [ ! -d /sys/module/nvidia ]; then
      ${pkgs.kmod}/bin/modprobe --ignore-install nvidia || exit 1
    fi

    for _ in 1 2 3 4 5 6 7 8 9 10; do
      set -- /proc/driver/nvidia/gpus/*/power
      [ -e "$1" ] && break
      ${pkgs.coreutils}/bin/sleep 0.2
    done

    gpus=()
    for p in /proc/driver/nvidia/gpus/*/power; do
      ${pkgs.gnugrep}/bin/grep -qE 'Runtime D3 status: *(Not supported|Disabled by default)' "$p" || continue
      bdf=''${p#/proc/driver/nvidia/gpus/}
      gpus+=("''${bdf%/power}")
    done
    [ ''${#gpus[@]} -eq 0 ] && exit 0

    # nvidia_uvm/modeset/drm mantienen referencias que impiden desvincular
    # la GPU.
    mods=()
    for m in nvidia_drm nvidia_modeset nvidia_uvm; do
      [ -d "/sys/module/$m" ] && mods+=("$m")
    done
    [ ''${#mods[@]} -gt 0 ] && { ${pkgs.kmod}/bin/rmmod "''${mods[@]}" || exit 1; }

    for bdf in "''${gpus[@]}"; do
      echo "$bdf" > /sys/bus/pci/drivers/nvidia/unbind || exit 1
      echo "$bdf" > /sys/bus/pci/drivers/nvidia/bind || exit 1
    done

    [ ''${#mods[@]} -gt 0 ] && { ${pkgs.kmod}/bin/modprobe -a "''${mods[@]}" || exit 1; }
    exit 0
  '';
in
{
  imports = [
    ./hardware-configuration.nix
    ./theme.nix
    ./models.nix

    # Núcleo
    ../../system/core/autoupgrade.nix
    ../../system/core/boot.nix
    ../../system/core/packages.nix

    # Escritorio
    ../../system/desktop/niri.nix
    # ../../system/desktop/plasma.nix

    # Gestor de sesión
    ../../system/greeter/greetd.nix

    # Hardware
    ../../system/hardware/audient.nix
    ../../system/hardware/bluetooth.nix
    ../../system/hardware/network-hardened.nix
    ../../system/hardware/nuphy.nix
    ../../system/hardware/nvidia.nix

    # Servicios
    ../../system/services/audio.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/services/nix.nix
    ../../system/services/ollama.nix
    # ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/searxng.nix
    ../../system/services/stylix.nix
    ../../system/services/system.nix
    ../../system/services/virtualization.nix
    # ../../system/services/wivrn.nix
  ];

  # Overlay de Artcraft (suite creativa) solo para PC/Laptop (no usado en Ally)
  nixpkgs.overlays = [
    inputs.artcraft.overlays.default
  ];

  # --- IDENTIDAD, RED Y LOCALIZACIÓN ---
  networking = {
    hostName = "laptop";
    networkmanager.enable = true;
    firewall.enable = true;
  };

  time.timeZone = "America/Argentina/Buenos_Aires";
  i18n.defaultLocale = "es_AR.UTF-8";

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

  services = {
    earlyoom = {
      enable = true;
      freeMemThreshold = 5;
      freeSwapThreshold = 5;
    };

    fstrim.enable = true;
    upower.enable = true;

    # --- ENERGÍA, TÉRMICA Y CPU (i7-8750H + TLP) ---
    undervolt = {
      enable = true;
      coreOffset = -160;
      gpuOffset = -65;
      uncoreOffset = -70;
      temp = 90;
    };

    thermald.enable = true;

    tlp = {
      enable = true;
      settings = {
        CPU_SCALING_GOVERNOR_ON_AC = "performance";
        CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

        CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
        CPU_ENERGY_PERF_POLICY_ON_BAT = "power";

        # En batería corta el Turbo y limita al 65 % para priorizar autonomía
        CPU_MIN_PERF_ON_AC = 0;
        CPU_MAX_PERF_ON_AC = 100;
        CPU_MIN_PERF_ON_BAT = 0;
        CPU_MAX_PERF_ON_BAT = 65;

        CPU_BOOST_ON_AC = 1;
        CPU_BOOST_ON_BAT = 0;
        CPU_HWP_DYN_BOOST_ON_BAT = 0;

        PLATFORM_PROFILE_ON_AC = "performance";
        PLATFORM_PROFILE_ON_BAT = "low-power";

        # Limita la iGPU UHD 630 en batería para ahorrar consumo gráfico
        INTEL_GPU_MIN_FREQ_ON_BAT = 350;
        INTEL_GPU_MAX_FREQ_ON_BAT = 800;
        INTEL_GPU_BOOST_FREQ_ON_BAT = 800;

        RUNTIME_PM_ON_AC = "on";
        RUNTIME_PM_ON_BAT = "auto";
        # Se excluye NVIDIA para que la gestione el driver con RTD3 (se conserva mei_me del valor por defecto de TLP)
        RUNTIME_PM_DRIVER_DENYLIST = "mei_me nouveau nvidia";

        PCIE_ASPM_ON_AC = "default";
        PCIE_ASPM_ON_BAT = "powersupersave";

        AHCI_RUNTIME_PM_ON_AC = "on";
        AHCI_RUNTIME_PM_ON_BAT = "auto";

        SATA_LINKPWR_ON_BAT = "med_power_with_dipm";

        WIFI_PWR_ON_AC = "off";
        WIFI_PWR_ON_BAT = "on";

        SOUND_POWER_SAVE_ON_AC = 0;
        SOUND_POWER_SAVE_ON_BAT = 1;
        SOUND_POWER_SAVE_CONTROLLER = "Y";

        USB_AUTOSUSPEND = 1;
        USB_EXCLUDE_AUDIO = 1;
        USB_EXCLUDE_BTUSB = 1;
        USB_EXCLUDE_PHONE = 1;

        DEVICES_TO_DISABLE_ON_BAT_NOT_IN_USE = "bluetooth";
      };
    };
  };

  # --- GRÁFICOS (INTEL iGPU + NVIDIA PRIME OFFLOAD) ---
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  hardware.nvidia = {
    # RTD3 en Turing solo funciona con el módulo propietario y sin GSP.
    open = false;
    gsp.enable = false;
    moduleParams = {
      nvidia.NVreg_EnableGpuFirmware = 0;
      # PRIME fija fbdev=1; es el único valor que hay que forzar.
      nvidia-drm.fbdev = lib.mkForce 0;
    };
    powerManagement = {
      finegrained = true;
    };
    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # --- KERNEL Y SYSCTL ---
  # El swap está cifrado y se desbloquea en el initrd, así que el kernel puede
  # reanudar desde ahí. Sin esto no se pasa `resume=` y la imagen se descarta.
  boot.resumeDevice = "/dev/mapper/luks-b54de5c2-237d-49ea-81d6-78bb5120d27f";

  boot.kernelParams = [
    "mem_sleep_default=deep"
    "intel_pstate=active"
    "i915.enable_fbc=1"
    "i915.enable_psr=1"
    "i915.fastboot=1"
    "nmi_watchdog=0"
    # Corrige: subir el brillo del teclado bajaba el de la pantalla
    # (Acer Predator PT515-51)
    "video.use_native_backlight=1"
    "acpi_backlight=native"
    # La unidad de re-sondeo se condiciona a este parámetro; el valor efectivo
    # del módulo sale de hardware.nvidia.moduleParams.
    "nvidia-drm.fbdev=0"
  ];

  # Vuelve a probar la dGPU desde un proceso antes de que nvidia_modeset/drm
  # la abran. Es la solución temporal al error de Linux 7.3 (#1507) y va en un
  # servicio porque udev carga nvidia con libkmod y no ejecuta `install`.
  systemd.services.nvidia-rtd3-rebind = {
    description = "Vuelve a probar la GPU NVIDIA para habilitar D3 en Linux 7.3+";
    after = [
      "systemd-modules-load.service"
      "systemd-udev-trigger.service"
    ];
    before = [
      "display-manager.service"
      "greetd.service"
      "ollama.service"
    ];
    wantedBy = [ "multi-user.target" ];
    # Solo aplica con fbdev=0; en la generación anterior nvidia_drm está en
    # uso y rmmod fallaría.
    unitConfig.ConditionKernelCommandLine = "nvidia-drm.fbdev=0";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      # Un fallo no debe abortar nixos-rebuild; el estado real se ve en /proc.
      ExecStart = "-${nvidiaRtd3Rebind}";
    };
  };

  # --- UDEV HWDB: corrige las teclas de brillo del teclado ---
  # (Predator PT515-51)
  # Subir el brillo del teclado emitía bajar el de la pantalla (0x87)
  # Bajar el brillo del teclado no emitía nada
  # Reasigna los códigos de tecla a kbdillumup/kbdillumdown e ignora los
  # que chocan
  # Códigos inferidos del modelo PH 315-52; verificados en esta unidad
  services.udev.extraHwdb = ''
    evdev:atkbd:dmi:bvn*:bvr*:bd*:svnAcer*:pnPredatorPT515-51:*
     KEYBOARD_KEY_ef=kbdillumup       # Fn+F10 / subir brillo teclado (era brightnessdown)
     KEYBOARD_KEY_f0=kbdillumdown     # Fn+F9 / bajar brillo teclado
     KEYBOARD_KEY_ce=unknown          # Fn+Right - también emitido por acpi-video, ignorar
     KEYBOARD_KEY_d9=unknown          # también brightnessup, ignorar
     KEYBOARD_KEY_ee=unknown          # también brightnessup, ignorar
  '';

  boot.kernel.sysctl = {
    # Agrupa escrituras para reducir despertares del SSD en batería
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.laptop_mode" = 5;
  };

  # --- USUARIOS Y PROGRAMAS ---
  users.users.${usuario} = {
    isNormalUser = true;
    description = "Lisandro Julian Roldán Barbato";
    extraGroups = [
      "wheel"
      "networkmanager"
      "kvm"
      "libvirtd"
      "render"
      "video"
      "audio"
      "gamemode"
      "i2c"
      "wireshark"
    ];
  };

  home-manager.users.${usuario} = import homeFile;

  # niri no debe abrir la dGPU.
  home-manager.sharedModules = [
    ({ ... }: {
      programs.niri.settings.debug = {
        ignore-drm-device = "/dev/dri/by-path/pci-0000:01:00.0-render";
        render-drm-device = "/dev/dri/by-path/pci-0000:00:02.0-render";
      };
    })
  ];

  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  system.stateVersion = "26.05";
}
