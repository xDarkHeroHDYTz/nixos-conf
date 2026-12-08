{
  config,
  lib,
  pkgs,
  ...
}:

  # sudo nixos-rebuild switch --flake .#pc --install-bootloader
  # sudo enroll-cachyos-eac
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

  specialisation.eac.configuration = {
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos-eac-bin;
    environment.systemPackages = [ pkgs.epic-games-launcher ];

    # El kernel EAC solo trae módulos NVIDIA open firmados.
    hardware.nvidia = {
      open = lib.mkForce true;
      gsp.enable = lib.mkForce true;
    };
  };
}
