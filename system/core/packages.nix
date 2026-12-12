{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.system.primaryUser = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "Usuario principal del sistema (derivado del nombre del archivo home, ej: lisandro.nix -> lisandro).";
  };

  config = {
    # Paquetes base instalados a nivel de todo el sistema operativo
    environment.systemPackages = with pkgs; [
    # --- Utilidades de Terminal & CLI ---
    bat
    fastfetch
    fzf
    neovim
    nh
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
  };
}
