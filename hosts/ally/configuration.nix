{ pkgs, ... }:

let
  cachyos = pkgs.linuxPackages_cachyos;
  # SteamOS/Bazzite enable the AMD private color properties, which gamescope
  # needs for night mode. CachyOS ships them disabled, so re-enable the option
  # in its generated kernel config.
  amdColorConfig = (pkgs.runCommand "linux-cachyos-config-amd-color" { } ''
    sed 's/^# CONFIG_AMD_PRIVATE_COLOR is not set$/CONFIG_AMD_PRIVATE_COLOR=y/' \
      ${cachyos.kernel.configfile} > $out
  '').overrideAttrs (_: {
    src = cachyos.kernel.configfile.src;
    extraVerPatch = cachyos.kernel.configfile.extraVerPatch;
    meta = cachyos.kernel.configfile.meta;
    passthru = cachyos.kernel.configfile.passthru;
  });
  amdColorKernel = cachyos.kernel.override {
    configfile = amdColorConfig;
    config = cachyos.kernel.config // { CONFIG_AMD_PRIVATE_COLOR = "y"; };
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ./theme.nix

    # Host-specific
    ./gaming.nix
    ./power.nix
    ./session.nix

    # Core
    ../../system/core/autoupgrade.nix
    ../../system/core/boot.nix
    ../../system/core/packages.nix

    # Desktop - Plasma 6 for touchscreen handheld
    ../../system/desktop/plasma.nix

    # Hardware
    ../../system/hardware/audient.nix
    ../../system/hardware/bluetooth.nix
    ../../system/hardware/network-hardened.nix
    # ../../system/hardware/nuphy.nix

    # Services
    ../../system/services/audio.nix
    ../../system/services/flatpak.nix
    ../../system/services/gaming.nix
    ../../system/services/keyring.nix
    ../../system/services/nix.nix
    # ../../system/services/ollama.nix
    ../../system/services/openssh.nix
    # ../../system/services/remote.nix
    ../../system/services/steam-session.nix
    ../../system/services/stylix.nix
    ../../system/services/system.nix
    # ../../system/services/virtualization.nix
  ];

  # Gaming Mode on boot; Desktop Mode from Steam's Big Picture button and back
  # from the "Return to Gaming Mode" desktop icon.
  services.steam-session = {
    enable = true;
    user = "lisandro";
    gamingSession = "steam";
    desktopSession = "plasma";
    deviceModel = "ROG Ally X";
    deviceVariant = "RC72LA";
  };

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
  boot.kernelPackages = pkgs.lib.mkForce (
    cachyos.extend (_final: _prev: { kernel = amdColorKernel; })
  );
  boot.kernelParams = [
    "mem_sleep_default=deep"
    "amd_pstate=active"
    "amdgpu.dcdebugmask=0x10"
    "amdgpu.vm_fragment_size=9"
    # Brightness control for AMD GPU
    "amdgpu.backlight=0"
    "video.use_native_backlight=1"
  ];

  boot.kernel.sysctl = {
    # Reduce writeback frequency on battery
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.laptop_mode" = 5;
    # Better suspend/resume
    "kernel.printk" = "3 3 3 3";
  };

  # --- BRIGHTNESS CONTROL ---
  # brightnessctl for CLI/DBus control, user in video group for /sys/class/backlight
  environment.systemPackages = with pkgs; [ brightnessctl ];

  # udev rule for brightness permissions (high priority to override systemd-backlight)
  services.udev.extraRules = ''
    # AMD GPU backlight
    SUBSYSTEM=="backlight", KERNEL=="amdgpu_bl*", \
      MODE="0664", GROUP="video", TAG+="uaccess"
    # ACPI video backlight (fallback)
    SUBSYSTEM=="backlight", KERNEL=="acpi_video*", \
      MODE="0664", GROUP="video", TAG+="uaccess"
  '';

  # systemd-backlight drop-in to preserve permissions
  systemd.services."systemd-backlight@" = {
    serviceConfig = {
      ExecStartPre = "/bin/sh -c 'chmod 0664 /sys/class/backlight/amdgpu_bl*/brightness /sys/class/backlight/amdgpu_bl*/max_brightness 2>/dev/null || true; chown root:video /sys/class/backlight/amdgpu_bl*/brightness /sys/class/backlight/amdgpu_bl*/max_brightness 2>/dev/null || true'";
    };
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
