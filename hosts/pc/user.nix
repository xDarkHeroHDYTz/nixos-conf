{ lib, ... }:

let
  username = import ./username.nix;
  fullName = "Lisandro Julian Roldán Barbato";
  homeDir = "/home/${username}";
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
    home = homeDir;
  };

  # Primary user for other modules (searxng, greetd, etc.)
  system.primaryUser = username;
}