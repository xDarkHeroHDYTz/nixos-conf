{
  pkgs,
  ...
}:

{
  # Paquetes base instalados a nivel de todo el sistema operativo
  environment.systemPackages = with pkgs; [
    # --- Utilidades de Terminal & CLI ---
    bat
    colmena
    disko
    fastfetch
    fzf
    neovim
    nh
    nixos-anywhere
    tealdeer
    tree
    wget

    # --- Hardware, Discos y Monitores ---
    ddcutil
    nvme-cli
    smartmontools

    # --- Seguridad, Cifrado y Arranque ---
    cryptsetup
    sbctl
    tpm2-tools
  ];

  hardware.i2c.enable = true;

  programs = {
    tmux.enable = true;
    localsend.enable = true;
    nix-ld.enable = true;
  };

  nixpkgs.config.allowUnfree = true;
}
