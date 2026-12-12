# ¡No modifiques este archivo! Fue generado por 'nixos-generate-config'
# y puede sobrescribirse en futuras ejecuciones. Hacé los cambios
# en /etc/nixos/configuration.nix.
{
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  fileSystems = {
    "/boot" = {
      device = "/dev/disk/by-uuid/220B-1ED6";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
    "/" = {
      device = "/dev/mapper/luks-e4f5f393-f48e-4e75-b082-dd9f32336167";
      fsType = "ext4";
      # Desactiva actualización de marcas de tiempo al leer para reducir escrituras en la NAND
      options = [ "noatime" ];
    };
  };

  boot.initrd.luks.devices = {
    # Raíz SSD: allowDiscards para TRIM + bypassWorkqueues para evitar cuellos de botella en CPU
    "luks-e4f5f393-f48e-4e75-b082-dd9f32336167" = {
      device = "/dev/disk/by-uuid/e4f5f393-f48e-4e75-b082-dd9f32336167";
      allowDiscards = true;
      bypassWorkqueues = true;
    };
    # Swap cifrada
    "luks-2cf93f25-4b7b-4667-ba82-c2c25890cd2c" = {
      device = "/dev/disk/by-uuid/2cf93f25-4b7b-4667-ba82-c2c25890cd2c";
      allowDiscards = true;
      bypassWorkqueues = true;
    };
  };

  swapDevices = [
    { device = "/dev/mapper/luks-2cf93f25-4b7b-4667-ba82-c2c25890cd2c"; }
  ];

  nixpkgs.hostPlatform = lib.mkDefault { system = "x86_64-linux"; };
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
