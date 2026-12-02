_:

{
  imports = [
    ./aesthetics.nix
    ./inputs.nix
    ./keybindings.nix
  ];

  programs.niri.settings = {
    spawn-at-startup = [
      # Pon lo que quieras que inicie junto a niri.
    ];

    hotkey-overlay = {
      skip-at-startup = true;
    };
  };
}
