{
  config,
  lib,
  pkgs,
  ...
}:

{
  # EACv2 usa systemd-boot firmado por CachyOS; lanzaboote no es compatible.
  boot.lanzaboote.enable = lib.mkForce false;

  # Crea la especialización "EAC" en systemd-boot: kernel cachyos-eac firmado,
  # parámetros de EACv2 (kexec_load_disabled, lockdown, LSM) y el servicio
  # easyanticheat_eos. El sistema base queda en linuxPackages_cachyos.
  chaotic.cachyos-eac.enable = true;

  # El módulo usa mkDefault y system/core/boot.nix define el kernel base.
  specialisation.eac.configuration.boot.kernelPackages =
    lib.mkForce pkgs.linuxPackages_cachyos-eac-bin;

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
