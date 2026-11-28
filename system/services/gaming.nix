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

  services.wivrn = {
    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };
}
