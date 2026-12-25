{
  pkgs,
  ...
}:

{
  # ntsync implementa las primitivas de sincronización NT (/dev/ntsync, 0666).
  # Forma parte del kernel de CachyOS y se carga al inicio.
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
    # Proton-Wineland x86-64-v3 va acá: Steam lo descubre por
    # STEAM_EXTRA_COMPAT_TOOLS_PATHS, no por el entorno FHS de extraPackages.
    extraCompatPackages = [ pkgs.proton-wineland-v3-bin ];
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = true;
  };

  # Juegos DX9/DX10/DX11 por DXVK (no aplica a DX12/vkd3d, Vulkan ni nativos):
  #   PROTON_DXVK_LOWLATENCY=1 %command%
  #   Frame pacing del fork dxvk-low-latency; no requiere Reflex.
  # Opcional:
  #   mangohud %command%                         # overlay
  #   DXVK_FRAME_PACE=low-latency-vrr            # pacing para VRR (requiere VRR;
  #   DXVK_FRAME_RATE=265                        #  ~5 % bajo el refresh, 280 Hz;
  #   DXVK_HUD=latencydetails,jitter             #  Wayland: wp_presentation v2)
  #   WAYLANDDRV_PRIMARY_MONITOR=DP-N            # abrir en otro monitor
  #   PROTON_UPSCALER_UPGRADE=1                  # reemplaza upscalers; puede crashear
  # `gamemoderun` no funciona en juegos de Steam: el runtime (pressure-vessel) no
  # encuentra libgamemode.so y el juego no se registra en GameMode
  # (ValveSoftware/steam-runtime#814). GameMode queda para apps fuera de Steam.
}
