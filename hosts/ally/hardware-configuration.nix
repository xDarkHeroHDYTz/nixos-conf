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
    "nvme"
    "xhci_pci"
    "thunderbolt"
    "usbhid"
    "usb_storage"
    "sd_mod"
    "sdhci_pci"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/mapper/luks-218a370b-5f65-4b77-94a6-c42f71f07746";
    fsType = "ext4";
    # Desactiva actualización de marcas de tiempo al leer para reducir escrituras en la NAND
    options = [ "noatime" ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/1BAB-DE89";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  boot.initrd.luks.devices = {
    # Raíz SSD: allowDiscards para TRIM + bypassWorkqueues para evitar cuellos de botella en CPU
    "luks-218a370b-5f65-4b77-94a6-c42f71f07746" = {
      device = "/dev/disk/by-uuid/218a370b-5f65-4b77-94a6-c42f71f07746";
      allowDiscards = true;
      bypassWorkqueues = true;
    };
    # Swap cifrada
    "luks-94328783-29e7-444d-a2e1-9168fdb0d1fa" = {
      device = "/dev/disk/by-uuid/94328783-29e7-444d-a2e1-9168fdb0d1fa";
      allowDiscards = true;
      bypassWorkqueues = true;
    };
  };

  swapDevices = [
    { device = "/dev/mapper/luks-94328783-29e7-444d-a2e1-9168fdb0d1fa"; }
  ];

  nixpkgs.hostPlatform = lib.mkDefault { system = "x86_64-linux"; };
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
