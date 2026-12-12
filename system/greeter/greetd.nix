{
  config,
  pkgs,
  ...
}:

{
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --remember --remember-user-session --asterisks --container-padding 3 --width 60 --window-padding 2 --time --battery --no-xsession-wrapper --cmd niri-session";
        # Inicia la sesión de niri con login automático, sin prompt
        # command = "niri-session";
        user = config.system.primaryUser;
      };
    };
  };

  # Evita que greetd se quede colgado al apagar.
  # Referencia: https://www.reddit.com/r/NixOS/comments/u0cdpi/tuigreet_with_xmonad_how/

  systemd = {
    # Evita que se quede colgado al apagar
    settings = {
      Manager = {
        DefaultTimeoutStopSec = "10s";
      };
    };
    services.greetd.serviceConfig = {
      Type = "idle";
      StandardInput = "tty";
      StandardOutput = "tty";
      StandardError = "journal";
      TTYReset = true;
      TTYVHangup = true;
      TTYVTDisallocate = true;
    };
  };
}
