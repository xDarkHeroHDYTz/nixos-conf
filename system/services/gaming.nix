{
  pkgs,
  ...
}:

{
  # NT sync primitives (/dev/ntsync, 0666). Secure Boot está desactivado: el módulo
  # sin firmar carga igual, no hacía falta desactivar nada.
  boot.kernelModules = [ "ntsync" ];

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
      # Overlay y rendimiento
      mangohud
      pkgsi686Linux.mangohud
      gamemode
      pkgsi686Linux.gamemode

      # Multimedia / VA-API / Vulkan
      libva
      pkgsi686Linux.libva
      vulkan-loader
      pkgsi686Linux.vulkan-loader

      # Códecs / video (gstreamer 1.x)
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
  # PROTON_ENABLE_NTSYNC=1 # Requiere /dev/ntsync (boot.kernelModules arriba)
  # CS2 es nativo, pero corre dentro del runtime "sniper" de Steam (no Proton).
  # Ahí `gamemoderun` falla al cargar libgamemode.so y el juego queda sin
  # Gamemode. Usar solo `mangohud %command%`; para probar Gamemode, quitarlo.
  # mangohud %command%
}
