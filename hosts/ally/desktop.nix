# SDDM y paquetes del escritorio Plasma del Ally.
{
  pkgs,
  ...
}:

{
  # --- GREETER SDDM (Plasma / táctil) ---
  # `services.steam-session` habilita SDDM y su autologin; estos ajustes solo
  # afectan al greeter, que solo se muestra si se pierde el autologin.
  services.displayManager.sddm = {
    extraPackages = with pkgs; [ kdePackages.qtvirtualkeyboard ];

    settings = {
      General = {
        InputMethod = "virtualkeyboard";
        DisplayServer = "wayland";
      };
      Theme = {
        Current = "breeze";
        CursorTheme = "breeze_cursors";
      };
      Wayland.EnableHiDPI = true;
      X11.EnableHiDPI = true;
    };
  };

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
