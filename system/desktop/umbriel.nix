_: {
  # home/umbriel es un módulo de Home Manager, no de NixOS.
  home-manager.sharedModules = [ ../../home/umbriel/common.nix ];

  programs.umbriel.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
