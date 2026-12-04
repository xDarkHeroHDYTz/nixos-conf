{
  pkgs,
  ...
}:

{
  # home/niri es un módulo de Home Manager, no de NixOS.
  home-manager.sharedModules = [ ../../home/niri/common.nix ];

  programs.niri.enable = true;

  environment = {
    pathsToLink = [
      "/share/applications"
      "/share/xdg-desktop-portal"
    ];

    sessionVariables.NIXOS_OZONE_WL = "1";

    systemPackages = with pkgs; [
      xwayland-satellite
    ];
  };
}
