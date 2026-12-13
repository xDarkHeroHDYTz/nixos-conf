{
  pkgs,
  lib,
  ...
}:

{
  home-manager.sharedModules = [ ../../home/pkgconf/plasma.nix ];

  services = {
    desktopManager.plasma6.enable = true;
    # Los hosts que inician Plasma directamente (ej. un selector de sesión estilo
    # SteamOS) pueden habilitar SDDM normalmente; greetd sigue siendo el predeterminado.
    displayManager.sddm.enable = lib.mkDefault false;
  };

  xdg.portal.extraPortals = with pkgs; [
    kdePackages.xdg-desktop-portal-kde
    xdg-desktop-portal-gtk
  ];

  programs.kde-pim.enable = false;

  # Plasma 6 activa Orca por defecto y con él speech-dispatcher, desactivado en
  # system/core/system.nix. Aquí no se usa lector de pantalla.
  services.orca.enable = false;

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    konsole
    kate
    dolphin
    ark
    kfind
    elisa
    gwenview
    okular
    dragon
    kcalc
    kwalletmanager
    khelpcenter
    plasma-browser-integration
    konversation
    ktorrent
    krdc
    krfb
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
