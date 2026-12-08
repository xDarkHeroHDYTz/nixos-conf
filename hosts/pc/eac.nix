{
  config,
  lib,
  pkgs,
  ...
}:

{
  # EACv2 usa systemd-boot firmado por CachyOS; lanzaboote no es compatible.
  boot.lanzaboote.enable = lib.mkForce false;

  chaotic.cachyos-eac.enable = true;

  # Con Secure Boot activo systemd-boot solo arranca kernels firmados.
  # Firmamos los kernels base con sbctl; el de EAC ya viene firmado por CachyOS.
  boot.loader.systemd-boot.extraInstallCommands = ''
    for kernel in ${config.boot.loader.efi.efiSysMountPoint}/EFI/nixos/*-bzImage.efi; do
      [ -e "$kernel" ] || continue
      case "$kernel" in
        *cachyos-eac*) continue ;;
      esac
      ${pkgs.sbctl}/bin/sbctl sign "$kernel"
    done
  '';

  # Enrola la CA de CachyOS en la db de sbctl: sudo enroll-cachyos-eac
  environment.systemPackages = [ pkgs.linux_cachyos-eac-bin.enroll ];

  services.flatpak = {
    packages = [ "com.epicgames.launcher" ]; # El launcher nativo se autoactualiza y falla en NixOS; usamos el Flatpak.
    overrides = {
      "com.epicgames.launcher".Context.filesystems = [ "/home/lisandro/Games" ]; # Sin esto el sandbox ve `$HOME` como un tmpfs de 16 GB y reporta ~15,6 GB.
    };
  };

  specialisation.eac.configuration = {
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos-eac-bin;

    # El kernel EAC solo trae módulos NVIDIA open firmados.
    hardware.nvidia = {
      open = lib.mkForce true;
      gsp.enable = lib.mkForce true;
    };
  };
}
