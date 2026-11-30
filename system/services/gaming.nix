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
      # Overlay & performance
      mangohud
      pkgsi686Linux.mangohud
      gamemode
      pkgsi686Linux.gamemode

      # Multimedia / VA-API / Vulkan
      libva
      pkgsi686Linux.libva
      vulkan-loader
      pkgsi686Linux.vulkan-loader
      vdpauinfo
      pkgsi686Linux.vdpauinfo

      # Codecs / video (gstreamer 1.x)
      gst_all_1.gstreamer
      pkgsi686Linux.gst_all_1.gstreamer
      gst_all_1.gst-plugins-base
      pkgsi686Linux.gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      pkgsi686Linux.gst_all_1.gst-plugins-good
      gst_all_1.gst-plugins-bad
      pkgsi686Linux.gst_all_1.gst-plugins-bad

      # Audio
      pipewire
      pkgsi686Linux.pipewire
      libpulseaudio
      pkgsi686Linux.libpulseaudio
    ];
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = true;
  };

  # Parámetros de lanzamiento recomendados (NVIDIA)
  # WAYLANDDRV_PRIMARY_MONITOR=(Salida) # Si se abre en otro monitor
  # PROTON_DXVK_LOWLATENCY=1 # Si no tiene Reflex nativo
  # PROTON_DLSS_UPGRADE=1 # En juegos puede provocar crasheos
  # PROTON_ENABLE_NVAPI=1
  # DXVK_NVAPI_VKREFLEX=1
  # PROTON_ENABLE_NTSYNC=1 # Con secure boot y el kernel de CachyOS no funciona (Modulo no firmado)
  # mangohud gamemoderun %command%

  services.wivrn = {
    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };
}
