_:

{
  # --- USUARIOS DEL LAPTOP ---
  users.users = {
    lisandro = {
      isNormalUser = true;
      description = "Lisandro Julian Roldán Barbato";
      extraGroups = [
        "wheel"
        "networkmanager"
        "kvm"
        "libvirtd"
        "render"
        "video"
        "audio"
        "gamemode"
        "i2c"
        "wireshark"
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
