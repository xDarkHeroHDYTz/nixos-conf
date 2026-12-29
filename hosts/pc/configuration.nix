{
  inputs,
  pkgs,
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
    ../../system/core/eac.nix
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
    # ../../system/hardware/bluetooth.nix
    # ../../system/hardware/network-hardened.nix
    ../../system/hardware/nuphy.nix
    ../../system/hardware/nvidia.nix
    ../../system/hardware/pengvin-nouveau.nix

    # Servicios
    ../../system/services/audio.nix
    ../../system/services/epic-games.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/searxng.nix
    ../../system/services/stylix.nix
    ../../system/services/virtualization.nix
    ../../system/services/xr.nix
  ];

  services.displayManager.noctalia-greeter.settings.keyboard = {
    layout = "us";
    variant = "altgr-intl";
  };

  # Artcraft overlay (creative suite) solo para PC/Laptop (no usado en Ally)
  nixpkgs.overlays = [
    inputs.artcraft.overlays.default
  ];

  # --- IDENTIDAD, RED Y LOCALIZACIÓN ---
  networking = {
    hostName = "pc";
    networkmanager.enable = true;
    firewall.enable = true;
    # Sin WWAN en este equipo: el demonio solo consume y sondea módems.
    modemmanager.enable = false;
  };

  time.timeZone = "America/Argentina/Buenos_Aires";
  i18n.defaultLocale = "es_AR.UTF-8";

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
    power-profiles-daemon.enable = true;

    # El módulo de NVIDIA activa acpid; logind ya gestiona el botón de encendido.
    acpid.enable = false;

    # Control de curva/ventilación de GPU y RGB
    lact.enable = true;
    hardware.openrgb.enable = true;

    # Mantiene el modelo residente en VRAM entre consultas de OpenCode.
    ollama.environmentVariables.OLLAMA_KEEP_ALIVE = "30m";
  };

  # El PC es estacionario: fijar PPD en performance al arrancar (setea gobernador
  # y EPP; power-saver capa la CPU a 3.0 GHz).
  systemd.services.power-profiles-performance = {
    description = "Fijar perfil performance de power-profiles-daemon";
    after = [ "power-profiles-daemon.service" ];
    requires = [ "power-profiles-daemon.service" ];
    wantedBy = [ "graphical.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.power-profiles-daemon}/bin/powerprofilesctl set performance";
    };
  };

  # --- CPU, ARRANQUE Y GRÁFICOS (RYZEN + NVIDIA) ---
  # Carga temprana de módulos NVIDIA para evitar conflictos visuales con Plymouth
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];

  # El swap está cifrado y se desbloquea en el initrd, así que el kernel puede
  # reanudar desde ahí. Sin esto no se pasa `resume=` y la imagen se descarta.
  boot.resumeDevice = "/dev/mapper/luks-2cf93f25-4b7b-4667-ba82-c2c25890cd2c";

  boot.kernelParams = [
    # Driver activo de amd-pstate (EPP por núcleo).
    "amd_pstate=active"
    # Evita que el NVMe entre en estados APST de los que tarda ~20-40s en despertar.
    "nvme_core.default_ps_max_latency_us=0"
    # El Maxio MAP1602 (FUTUREX LITE) también se traba con el host memory buffer.
    "nvme.max_host_mem_size_mb=0"
    "split_lock_detect=off"
    # El fbdev de nvidia-drm reserva el framebuffer con el modo más grande
    # (3840x2160 del LG) pero dibuja la consola con el modo más chico
    # (2560x1440 del AOC), así que el greeter queda en la esquina superior
    # izquierda del LG. Fijamos ambos conectores en 2560x1440, que es la
    # resolución nativa real de los dos monitores.
    "video=DP-2:2560x1440"
    "video=DP-3:2560x1440"
    # IOMMU (AMD/Ryzen): necesario para que cgroup_device_acl en virtualization.nix
    # aísle correctamente dispositivos NVIDIA/dri y evite escape de VM a GPU host.
    "amd_iommu=on"
    "iommu=pt"
  ];

  system.stateVersion = "26.05";
}
