{
  config,
  lib,
  pkgs,
  ...
}:

{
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
    # La 4070 usa módulos abiertos + GSP; el laptop Turing los desactiva sin mkForce.
    open = lib.mkDefault true;
    gsp.enable = lib.mkDefault true;

    moduleParams = {
      nvidia = {
        NVreg_EnableGpuFirmware = lib.mkDefault 1;
        NVreg_TemporaryFilePath = "/var/tmp";
      };
    };

    nvidiaSettings = true;
  };

  # Habilita CUDA en nixpkgs para los paquetes que lo soporten.
  # Caché binaria de CUDA (solo en hosts NVIDIA) para evitar compilación local.
  nixpkgs.config.cudaSupport = true;

  nix.settings.substituters = [ "https://cache.nixos-cuda.org" ];
  nix.settings.trusted-public-keys = [
    "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
  ];

  # Fuerza el máximo rendimiento de la GPU dedicada solo al jugar.
  programs.gamemode.settings.gpu.nv_powermizer_mode = 1;
}
