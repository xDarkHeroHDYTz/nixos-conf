{ pkgs, lib, ... }:

{
  services = {
    desktopManager.plasma6.enable = true;
    # Hosts that log into Plasma directly (e.g. a SteamOS-style session
    # switcher) can enable SDDM normally; greetd stays the default elsewhere.
    displayManager.sddm.enable = lib.mkDefault false;
  };

  # Portals used by Plasma and its GTK applications.
  xdg.portal.extraPortals = with pkgs; [
    kdePackages.xdg-desktop-portal-kde
    xdg-desktop-portal-gtk
  ];

  programs.kde-pim.enable = false;

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    # --- Terminal, Editores y Gestores de Archivos ---
    konsole # Reemplazado
    kate # Reemplazado por Neovim / Zed
    dolphin # Reemplazado por Nautilus
    ark # Reemplazado por File-roller (vía Nautilus)
    kfind # Reemplazado por Nautilus / FZF

    # --- Multimedia y Visores ---
    elisa # Reemplazado por Cliamp / MPV
    gwenview # Reemplazado por IMV / Nautilus
    okular # Reemplazado por Zathura / Okular en Home Manager si se requiere independiente
    dragon # Reemplazado por MPV

    # --- Utilidades y Sistema ---
    kcalc # Reemplazado por gnome-calculator
    kwalletmanager # Reemplazado por gnome-keyring
    khelpcenter
    plasma-browser-integration

    # --- Conectividad y Redes ---
    konversation
    ktorrent
    krdc
    krfb

    # --- Juegos preinstalados de KDE ---
    kmahjongg
    kmines
    kpat
    ksudoku
  ];

  environment.etc."xdg/baloofilerc".text = ''
    [Basic Settings]
    Indexing-Enabled=false
  '';

  # kded sincroniza el tema de Plasma a GTK y reescribe ~/.gtkrc-2.0 y
  # gtk-{3,4}.0/settings.ini como archivos reales, rompiendo los symlinks de
  # stylix (home-manager: "existing file ... would be clobbered"). Stylix es el
  # dueño del tema GTK, así que el módulo kded se desactiva.
  environment.etc."xdg/kded6rc".text = ''
    [Module-gtkconfig]
    autoload=false
  '';
}
