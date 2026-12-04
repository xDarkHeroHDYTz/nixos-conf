{
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    inputs.niri.homeModules.niri
    ./aesthetics.nix
    ./inputs.nix
    ./keybindings.nix
  ];

  programs.niri = {
    package = pkgs.niri;
    settings = {
      spawn-at-startup = [
        # Pon lo que quieras que inicie junto a niri.
      ];

      hotkey-overlay = {
        skip-at-startup = true;
      };
    };
  };
}
