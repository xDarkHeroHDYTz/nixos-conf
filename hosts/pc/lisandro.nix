{ lib, ... }:

let
  # Username derivado del nombre del archivo (lisandro.nix -> lisandro)
  username = lib.removeSuffix ".nix" (baseNameOf __curPos.file);
  fullName = "Lisandro Julian Roldán Barbato";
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
in
{
  # System-level user (NixOS)
  users.users.${username} = {
    isNormalUser = true;
    description = fullName;
    extraGroups = extraGroups;
    home = "/home/${username}";
  };

  # Home-manager config for this user
  home-manager.users.${username} = { ... }: {
    home.username = username;
    home.stateVersion = "26.05";
  };

  # Primary user for other modules (searxng, greetd, etc.)
  system.primaryUser = username;
}