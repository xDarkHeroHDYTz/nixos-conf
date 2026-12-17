{
  pkgs,
  lib,
  ...
}:

{
  home-manager.sharedModules = [ ../../home/pkgconf/plasma.nix ];

  services = {
    desktopManager.plasma6.enable = true;
    # El host decide el greeter; system/greeter/sddm.nix lo habilita.
    displayManager.sddm.enable = lib.mkDefault false;
  };

  xdg.portal.extraPortals = with pkgs; [
    kdePackages.xdg-desktop-portal-kde
    xdg-desktop-portal-gtk
  ];

  programs.kde-pim.enable = false;

  # Vacío usa la variante cacheada de xwayland; la ruta de fuentes de fontDir
  # cambia el hash y obliga a compilarlo. Las apps X11 usan Xft/fontconfig.
  programs.xwayland.defaultFontPath = "";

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
  # gtk-{3,4}.0/settings.ini como archivos reales, rompiendo los enlaces
  # simbólicos de stylix (home-manager: "existing file ... would be clobbered").
  # Stylix es el dueño del tema GTK, así que el módulo kded se desactiva.
  environment.etc."xdg/kded6rc".text = ''
    [Module-gtkconfig]
    autoload=false
  '';
}
