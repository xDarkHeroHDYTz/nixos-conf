{
  config,
  lib,
  pkgs,
  ...
}:

{
  # EACv2 usa systemd-boot firmado por CachyOS; lanzaboote no es compatible.
  boot.lanzaboote.enable = lib.mkForce false;
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Kernel EAC 7.3.7 con módulos NVIDIA 620.85.02, para que userspace coincida.
  boot.kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos-eac-bin;

  # Secure Boot: los kernels base se firman con sbctl; el de EAC ya viene firmado.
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
}
