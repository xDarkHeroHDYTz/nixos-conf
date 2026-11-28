{ pkgs, ... }:

{
  # --- SDDM GREETER (Plasma / touch friendly) ---
  # `services.steam-session` enables SDDM and its autologin; these settings
  # only affect the greeter, which is only shown if autologin is ever lost.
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

  # Remove the runtime SDDM override used before the module refactor.
  systemd.tmpfiles.rules = [ "r /etc/sddm.conf.d/zzz-ally-session.conf" ];

  # --- DESKTOP MODE PACKAGES ---
  # system/desktop/plasma.nix removes most KDE applications to keep the base
  # system small; a handheld desktop is more usable with the essentials.
  environment.systemPackages = with pkgs; [
    # Touchscreen / virtual keyboard (Plasma's built-in input method)
    kdePackages.plasma-keyboard
    kdePackages.qtvirtualkeyboard

    # Desktop utilities
    kdePackages.konsole
    kdePackages.dolphin
    kdePackages.ark
    kdePackages.kate
    kdePackages.okular
    kdePackages.gwenview
    kdePackages.spectacle
    firefox
    kdePackages.plasma-nm
    kdePackages.plasma-pa
    kdePackages.plasma-systemmonitor
    kdePackages.kde-gtk-config
    kdePackages.kscreen
    kdePackages.kwallet-pam
    kdePackages.powerdevil
  ];
}
