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

    # El lanzador del menú debe usar el wrapper para levantar la red NAT.
    # Prioridad 1 para pisar el .desktop que instala el paquete virt-manager.
    ((pkgs.writeTextDir "share/applications/virt-manager.desktop" ''
      [Desktop Entry]
      Name=Virtual Machine Manager
      GenericName=Gestor de máquinas virtuales
      Comment=Gestione máquinas virtuales
      Exec=virt-manager-net
      Icon=virt-manager
      Terminal=false
      Type=Application
      Categories=System;Emulator;GTK;
      StartupWMClass=.virt-manager-wrapped
    '').overrideAttrs (old: {
      meta = (old.meta or { }) // { priority = 1; };
    }))

    (writeScriptBin "virt-manager-net" ''
      #!/usr/bin/env bash
      # Wrapper: inicia red default al abrir virt-manager, la detiene al cerrar.
      # Uso: virt-manager-net [args...]  (en lugar de virt-manager)
      set -euo pipefail

      NET="default"
      URI="qemu:///system"
      started=0

      # virsh sin -c usa qemu:///session para usuarios normales; la red vive en system.
      if virsh -c "$URI" net-start "$NET" >/dev/null 2>&1; then
        started=1
      fi

      # Trap para limpiar al salir (SIGINT, SIGTERM, EXIT).
      # Solo destruye si este wrapper la inició.
      cleanup() {
        if [ "$started" -eq 1 ]; then
          virsh -c "$URI" net-destroy "$NET" >/dev/null 2>&1 || true
        fi
      }
      trap cleanup EXIT INT TERM

      # Sin exec: con exec el trap EXIT no se ejecuta al cerrar virt-manager.
      virt-manager "$@"
    '')
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
