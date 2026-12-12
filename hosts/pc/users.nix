_:

{
  # --- USUARIOS DEL PC ---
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
      ];
      home = "/home/lisandro";
    };
    # marcelo = {
    #   isNormalUser = true;
    #   description = "Marcelo Testing Example";
    #   extraGroups = [
    #     "render"
    #     "video"
    #     "audio"
    #     "gamemode"
    #     "i2c"
    #   ];
    #   home = "/home/marcelo";
    # };
  };

  home-manager.users = {
    lisandro = import ./lisandro.nix;
    # marcelo = import ./marcelo.nix;
  };

  # Usuario principal para otros modulos (searxng, greetd, etc.)
  system.primaryUser = "lisandro";
}
