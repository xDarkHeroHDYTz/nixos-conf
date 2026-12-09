{
  inputs,
  ...
}:
{
  # nixpkgs-xr: overlay + binary cache for XR/VR/AR packages (WiVRn, OpenXR, SlimeVR, etc.)
  # Binary cache: nix-community.cachix.org
  imports = [ inputs.nixpkgs-xr.nixosModules.nixpkgs-xr ];

  # WiVRn VR streaming service
  services.wivrn = {
    enable = true;
    openFirewall = true;
    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };
}
