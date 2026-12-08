{
  pkgs,
  ...
}:

{
  # --- PAQUETES DE DESKTOP MODE ---
  # system/desktop/plasma.nix quita la mayoría de apps KDE para mantener el
  # sistema chico; un escritorio handheld es más usable con lo esencial.
  environment.systemPackages = with pkgs; [
    # Pantalla táctil / teclado virtual (método de entrada integrado de Plasma)
    kdePackages.plasma-keyboard
    kdePackages.qtvirtualkeyboard

    # Utilidades de escritorio
    kdePackages.dolphin
    kdePackages.ark
    kdePackages.okular
    kdePackages.gwenview
    kdePackages.spectacle
    kdePackages.plasma-nm
    kdePackages.plasma-pa
    kdePackages.plasma-systemmonitor
    kdePackages.kscreen
    kdePackages.kwallet-pam
    kdePackages.powerdevil
  ];
}
