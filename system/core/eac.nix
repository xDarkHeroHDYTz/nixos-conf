{
  config,
  lib,
  pkgs,
  ...
}:

{
  # EACv2 usa systemd-boot firmado por CachyOS; lanzaboote no es compatible.
  boot = {
    kernelPackages = lib.mkForce pkgs.linuxPackages_cachyos-eac-bin;

    lanzaboote.enable = lib.mkForce false;

    loader = {
      efi.canTouchEfiVariables = true;

      systemd-boot = {
        enable = true;

        # Secure Boot: los kernels base se firman con sbctl; el de EAC ya viene firmado.
        extraInstallCommands = ''
          for kernel in ${config.boot.loader.efi.efiSysMountPoint}/EFI/nixos/*-bzImage.efi; do
            [ -e "$kernel" ] || continue
            case "$kernel" in
              *cachyos-eac*) continue ;;
            esac
            ${pkgs.sbctl}/bin/sbctl sign "$kernel"
          done
        '';
      };
    };
  };

  # Enrola la CA de CachyOS en la db de sbctl: sudo enroll-cachyos-eac
  environment.systemPackages = [ pkgs.linux_cachyos-eac-bin.enroll ];
}
