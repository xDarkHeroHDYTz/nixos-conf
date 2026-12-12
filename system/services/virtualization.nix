{
  pkgs,
  ...
}:

{
  programs.virt-manager.enable = true;

  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu;
        vhostUserPackages = with pkgs; [
          virtiofsd
        ];
        swtpm.enable = true;
      };
    };
    spiceUSBRedirection.enable = true;
  };

  environment.systemPackages = with pkgs; [
    dnsmasq
    vulkan-tools
    (writeScriptBin "virt-manager-net" ''
      #!/usr/bin/env bash
      # Wrapper: inicia red default al abrir virt-manager, la detiene al cerrar.
      # Uso: virt-manager-net [args...]  (en lugar de virt-manager)
      set -euo pipefail

      NET="default"
      virsh net-start "$NET" >/dev/null 2>&1 || true

      # Trap para limpiar al salir (SIGINT, SIGTERM, EXIT)
      cleanup() {
        virsh net-destroy "$NET" >/dev/null 2>&1 || true
      }
      trap cleanup EXIT INT TERM

      exec virt-manager "$@"
    '')
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
