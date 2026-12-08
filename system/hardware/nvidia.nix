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
    # El kernel cachyos-eac (linuxPackages_cachyos-eac-bin) solo expone nvidiaPackages.stable (620.85.02).
    # El kernel regular (linuxPackages_cachyos o nixpkgs) expone latest y stable.
    # Usamos stable como fallback cuando latest no existe (p.ej. cachyos-eac-bin).
    package =
      if config.isSpecialisation then
        config.boot.kernelPackages.nvidiaPackages.stable
      else
        config.boot.kernelPackages.nvidiaPackages.latest or config.boot.kernelPackages.nvidiaPackages.stable;
    modesetting.enable = true;
    powerManagement.enable = true;
    # La 4070 usa módulos abiertos + GSP; el portátil Turing los desactiva sin mkForce.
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

  # nvidia-sleep.sh usa #!/bin/bash, que no existe en NixOS; sin esto
  # systemd falla al suspender con 203/EXEC.
  systemd.services = {
    nvidia-suspend.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh suspend";
    nvidia-resume.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh resume";
    nvidia-hibernate.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh hibernate";
  };

  # Caché binaria de CUDA (solo en equipos NVIDIA) para evitar compilación local.
  nixpkgs.config.cudaSupport = true;

  nix.settings.substituters = [ "https://cache.nixos-cuda.org" ];
  nix.settings.trusted-public-keys = [
    "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
  ];

  # Fuerza el máximo rendimiento de la GPU dedicada solo al jugar.
  programs.gamemode.settings.gpu.nv_powermizer_mode = 1;
}
