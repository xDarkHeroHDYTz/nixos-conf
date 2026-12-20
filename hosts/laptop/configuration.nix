{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./models.nix
    ./theme.nix
    ./users.nix

    # Núcleo
    ../../system/core/boot.nix
    ../../system/core/nix.nix
    ../../system/core/packages.nix
    ../../system/core/system.nix

    # Escritorio
    ../../system/desktop/umbriel.nix
    # ../../system/desktop/plasma.nix

    # Gestor de sesión
    ../../system/greeter/noctalia-greeter.nix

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
    ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/searxng.nix
    ../../system/services/stylix.nix
    ../../system/services/virtualization.nix
    # ../../system/services/xr.nix
  ];

  services.displayManager.noctalia-greeter.settings.keyboard = {
    layout = "latam";
  };

  # Overlay de Artcraft (suite creativa) solo para PC/Laptop (no usado en Ally)
  nixpkgs.overlays = [
    inputs.artcraft.overlays.default
  ];

  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  # --- IDENTIDAD, RED Y LOCALIZACIÓN ---
  networking = {
    hostName = "laptop";
    networkmanager.enable = true;
    firewall.enable = true;
  };

  # Desactiva el WoL mágico del Ethernet; no se usa. Durante el runtime
  # suspend r8169 activa WAKE_PHY para detectar el cable, no WoL mágico.
  # También desactiva wakes innecesarios en S3 para reducir el consumo en
  # suspensión; quedan tapa y botón de encendido.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="net", ENV{ID_NET_DRIVER}=="r8169", RUN+="${pkgs.ethtool}/bin/ethtool -s %k wol d"
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:14.0", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:1b.4", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:1d.7", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:01:00.2", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:40:00.0", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="i2c", ATTR{name}=="ELAN0504:00", ATTR{power/wakeup}="disabled"
  '';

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
      freeSwapThreshold = 50;
    };

    fstrim.enable = true;
    upower.enable = true;

    # --- ENERGÍA, TÉRMICA Y CPU (i7-8750H + TLP) ---
    undervolt = {
      enable = true;
      coreOffset = -160;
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

        # En batería corta el Turbo y limita la frecuencia. 65 % no limitaba
        # nada: la base (2.2 GHz) ya es ~54 % del turbo máximo (4.1 GHz).
        # 40 % ≈ 1.64 GHz, suficiente para ofimática/estudio.
        CPU_MIN_PERF_ON_AC = 0;
        CPU_MAX_PERF_ON_AC = 100;
        CPU_MIN_PERF_ON_BAT = 0;
        CPU_MAX_PERF_ON_BAT = 40;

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
    # 620.85.02 cuelga UVM al crear el primer contexto CUDA tras despertar
    # de RTD3 en Turing (video-codec-probe de Discord). 580 LTSB (hasta 2028)
    # mantiene RTD3/D3cold en Turing con el módulo propietario y sin GSP.
    package = lib.mkForce config.boot.kernelPackages.nvidiaPackages.legacy_580;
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

  # El kernel CachyOS 7.3 deja la RTX 2060 activa desde el arranque sin RTD3
  # (Video Memory: Active, ~2-3 W extra). Usar LTS 6.18, que suspende la GPU.
  boot.kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos-lts;

  boot.kernelParams = [
    "mem_sleep_default=deep"
    "intel_pstate=active"
    "i915.enable_fbc=1"
    "i915.enable_psr=1"
    "i915.fastboot=1"
    "nmi_watchdog=0"
    # El firmware declara ASPM no soportado y el kernel lo desactiva; forzarlo
    # permite que TLP aplique powersupersave en batería.
    "pcie_aspm=force"
    # IOMMU (Intel): necesario para que cgroup_device_acl en virtualization.nix
    # aísle correctamente dispositivos NVIDIA/dri y evite escape de VM a GPU host.
    "intel_iommu=on"
    "iommu=pt"
    # Corrige: subir el brillo del teclado bajaba el de la pantalla
    # (Acer Predator PT515-51)
    "video.use_native_backlight=1"
    "acpi_backlight=native"
  ];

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

  # Tareas de mantenimiento Persistent=yes no deben ejecutarse en batería
  # después de reanudar si perdieron su horario.
  systemd.services = {
    nix-optimise.unitConfig.ConditionACPower = true;
    nix-gc.unitConfig.ConditionACPower = true;
    fstrim.unitConfig.ConditionACPower = true;
    fwupd-refresh.unitConfig.ConditionACPower = true;

    # La HDA NVIDIA mantiene despierta la dGPU al sondearse/despertar (RTD3
    # incompleto); desvincularla deja el audio interno Intel y suspende la RTX.
    # shortcut: sin audio HDMI/DP en la dGPU; quitar si NVIDIA lo corrige.
    nvidia-hda-unbind = {
      description = "Desvincular la HDA NVIDIA para permitir suspender la dGPU";
      wantedBy = [ "multi-user.target" ];
      after = [ "systemd-udev-trigger.service" ];
      before = [ "display-manager.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        for _ in $(seq 1 50); do
          if [ -e /sys/bus/pci/drivers/snd_hda_intel/0000:01:00.1 ]; then
            echo 0000:01:00.1 > /sys/bus/pci/drivers/snd_hda_intel/unbind
            break
          fi
          sleep 0.1
        done
      '';
    };

    # XHC (xHCI Intel) sigue habilitado como wake ACPI de S3 aunque se
    # desactive el wakeup PCI; se apaga para que no retenga alimentación.
    laptop-disable-xhc-wakeup = {
      description = "Deshabilitar wake ACPI de XHC en S3";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        enabled=0
        while read -r dev state status rest; do
          if [ "$dev" = "XHC" ] && [ "$status" = "*enabled" ]; then
            enabled=1
          fi
        done < /proc/acpi/wakeup
        if [ "$enabled" = 1 ]; then
          echo XHC > /proc/acpi/wakeup
        fi
      '';
    };
  };

  system.stateVersion = "26.05";
}
