{
  lib,
  inputs,
  ...
}:

let
  homeFile = ./lisandro.nix;
  usuario = lib.removeSuffix ".nix" (baseNameOf homeFile);
in
{
  imports = [
    ./hardware-configuration.nix
    ./models.nix
    ./theme.nix

    # Núcleo
    ../../system/core/boot.nix
    ../../system/core/eac.nix
    ../../system/core/packages.nix

    # Escritorio
    ../../system/desktop/niri.nix
    # ../../system/desktop/plasma.nix

    # Gestor de sesión
    # ../../system/greeter/greetd.nix
    ../../system/greeter/sddm.nix

    # Hardware
    ../../system/hardware/audient.nix
    # ../../system/hardware/bluetooth.nix
    # ../../system/hardware/network-hardened.nix
    ../../system/hardware/nuphy.nix
    ../../system/hardware/nvidia.nix

    # Servicios
    ../../system/services/audio.nix
    ../../system/services/epic-games.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/services/nix.nix
    ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/searxng.nix
    ../../system/services/stylix.nix
    ../../system/services/system.nix
    ../../system/services/virtualization.nix
    ../../system/services/xr.nix
  ];

  # Usuario principal (derivado del nombre del archivo home: lisandro.nix -> lisandro)
  system.primaryUser = usuario;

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
    # Evita que el NVMe entre en estados APST de los que tarda ~20-40s en despertar.
    "nvme_core.default_ps_max_latency_us=0"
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

  # --- USUARIOS Y HOME MANAGER ---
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
    ];
  };

  home-manager.users.${usuario} = import homeFile;

  system.stateVersion = "26.05";
}
