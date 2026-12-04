{
  config,
  pkgs,
  ...
}:

{
  boot.kernelParams = [
    "nvidia-drm.modeset=1"
    "nvidia-drm.fbdev=1"
    "nvidia.NVreg_EnableGpuFirmware=1"
    "nvidia.NVreg_TemporaryFilePath=/var/tmp"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vulkan-loader
      nvidia-vaapi-driver
    ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.latest;
    modesetting.enable = true;
    powerManagement.enable = true;
    open = true;
    nvidiaSettings = true;
  };

  # Habilita CUDA globalmente en nixpkgs para todos los paquetes que lo soporten.
  # Cache binaria CUDA (solo en hosts NVIDIA) para evitar compilación local.
  nixpkgs.config.cudaSupport = true;

  nix.settings.substituters = [ "https://cache.nixos-cuda.org" ];
  nix.settings.trusted-public-keys = [
    "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
  ];

  programs.gamemode.settings.gpu.nv_powermizer_mode = 1; # Fuerza "Prefer Maximum Performance" en GPU dedicada solo al jugar
}
