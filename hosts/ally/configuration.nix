{ pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./theme.nix

    # Core
    ../../system/core/autoupgrade.nix
    ../../system/core/boot.nix
    ../../system/core/packages.nix

    # Desktop - Plasma 6 for touchscreen handheld
    ../../system/desktop/plasma.nix

    # Greeter - SDDM for Plasma + session switching
    ../../system/greeter/greetd.nix

    # Hardware
    ../../system/hardware/audient.nix
    ../../system/hardware/bluetooth.nix
    # ../../system/hardware/network-hardened.nix
    # ../../system/hardware/nuphy.nix
    # ../../system/hardware/nvidia.nix
    ../../system/hardware/power.nix

    # Services
    ../../system/services/audio.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/services/nix.nix
    # ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/stylix.nix
    ../../system/services/system.nix
    # ../../system/services/virtualization.nix

    # Ally-specific modules
    ./ally-hardware.nix
    ./ally-gaming.nix
    ./ally-power.nix
    ./ally-session.nix
  ];

  # --- IDENTITY, NETWORK AND LOCALIZATION ---
  networking = {
    hostName = "ally";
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

  # --- MEMORY AND STORAGE ---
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
  };

  # --- GRAPHICS (AMD RDNA 3) ---
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vulkan-loader
      libva
      intel-media-driver
    ];
  };

  # --- KERNEL AND SYSCTL ---
  # CachyOS kernel from flake.nix (pkgs.linuxPackages_cachyos)
  boot.kernelParams = [
    "mem_sleep_default=deep"
    "amd_pstate=active"
    "amdgpu.dcdebugmask=0x10"
    "amdgpu.vm_fragment_size=9"
  ];

  boot.kernel.sysctl = {
    # Reduce writeback frequency on battery
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.laptop_mode" = 5;
    # Better suspend/resume
    "kernel.printk" = "3 3 3 3";
  };

  # --- USERS AND HOME MANAGER ---
  users.users = {
    "lisandro" = {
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
  };

  home-manager.users = {
    lisandro = import ./lisandro.nix;
  };

  system.stateVersion = "26.05";
}
