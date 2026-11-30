{ pkgs, ... }:

{
  programs.gamemode = {
    enable = true;
    enableRenice = true;
    settings = {
      general = {
        renice = 10;
        ioprio = 0;
        inhibit_screensaver = 1;
      };
      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 0;
      };
    };
  };

  programs.steam = {
    enable = true;
    extraPackages = with pkgs; [
      gamemode
      pkgsi686Linux.gamemode
    ];
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = true;
  };

  # Parametros de lanzamiento recomendados (NVIDIA)
  # WAYLANDDRV_PRIMARY_MONITOR=(Salida) # Si se abre en otro monitor
  # PROTON_DXVK_LOWLATENCY=1 # Si no tiene Reflex nativo
  # PROTON_DLSS_UPGRADE=1 # En juegos puede provocar crasheos
  # PROTON_ENABLE_NVAPI=1
  # DXVK_NVAPI_VKREFLEX=1
  # PROTON_ENABLE_NTSYNC=1
  # mangohud gamemoderun

  services.wivrn = {
    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };
}
