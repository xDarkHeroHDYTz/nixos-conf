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

  # Usuario principal para otros modulos (searxng, greetd, etc.)
  system.primaryUser = "lisandro";
}
