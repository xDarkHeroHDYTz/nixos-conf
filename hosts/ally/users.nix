_:

{
  # --- USUARIOS DE LA ALLY ---
  users.users = {
    lisandro = {
      isNormalUser = true;
      description = "Lisandro Julian Roldán Barbato";
      extraGroups = [
        "wheel"
        "networkmanager"
        "kvm"
        "render"
        "video"
        "audio"
        "gamemode"
        "i2c"
        "input"
      ];
      home = "/home/lisandro";
    };
  };

  home-manager.users = {
    lisandro = import ./lisandro.nix;
  };

  # Usuario principal del sistema (lo usan los módulos y tests que requieren uno).
  host.primaryUser = "lisandro";
}
