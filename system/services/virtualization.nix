{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Usuario humano del sistema; evita hardcodear el nombre.
  # Se puede sobrescribir con virtualisation.shareUser si hay varios.
  users = builtins.filter (n: config.users.users.${n}.isNormalUser) (
    builtins.attrNames config.users.users
  );
  usuario =
    if config.virtualisation ? shareUser && config.virtualisation.shareUser != null then
      config.virtualisation.shareUser
    else if builtins.length users > 0 then
      builtins.head users
    else
      throw "virtualization: no se encontró usuario con isNormalUser = true";
  home = config.users.users.${usuario}.home;
  group = config.users.users.${usuario}.group;
in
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

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # Carpeta compartida con las VMs Windows por SMB sobre la red NAT de libvirt.
  # Windows la monta como unidad de red; no requiere drivers ni WinFsp.
  systemd.tmpfiles.rules = [
    "d ${home}/Compartido 0755 ${usuario} ${group} -"
  ];

  services.samba = {
    enable = true;
    # Solo SMB2/3 por TCP 445: sin NetBIOS ni puertos 137-139.
    nmbd.enable = false;
    settings = {
      global = {
        "server string" = "NixOS";
        "workgroup" = "WORKGROUP";
        "security" = "user";
        "map to guest" = "Never";
        "server min protocol" = "SMB2";
        "disable netbios" = "yes";
        "load printers" = "no";
        "printing" = "bsd";
        "printcap name" = "/dev/null";
        "disable spoolss" = "yes";
        # Doble barrera: firewall + ACL de Samba.
        "hosts allow" = "127.0.0.1 192.168.122.0/24";
        "hosts deny" = "ALL";
      };

      Compartido = {
        # Samba no expande ~ en path; usar ruta absoluta.
        path = "${home}/Compartido";
        comment = "Archivos entre NixOS y Windows";
        browseable = "yes";
        "read only" = "no";
        "valid users" = usuario;
        # Los archivos creados desde Windows quedan como el usuario configurado.
        # Agregar contraseña: sudo smbpasswd -a <usuario>
        "force user" = usuario;
        "force group" = group;
        "create mask" = "0644";
        "directory mask" = "0755";
      };
    };
  };

  # 445 solo en la interfaz de la red NAT; el resto de interfaces sigue cerrado.
  # Con firewalld no se permiten reglas por interfaz; la zona libvirt maneja samba.
  # mkIf en el attrset completo para que sea {} cuando firewalld está activo.
  networking.firewall.interfaces = lib.mkIf (!config.services.firewalld.enable) {
    virbr0.allowedTCPPorts = [ 445 ];
  };

  # firewalld trae la zona libvirt desde el paquete libvirt.
  # Al definirla aquí para agregar samba, reemplazamos la zona del paquete.
  # shortcut: revisar si libvirt cambia la zona (target, services, rules).
  services.firewalld.zones.libvirt = lib.mkIf config.services.firewalld.enable {
    target = "ACCEPT";
    short = "libvirt";
    services = [
      "dhcp"
      "dhcpv6"
      "dns"
      "ssh"
      "tftp"
      "samba"
    ];
    protocols = [
      "icmp"
      "ipv6-icmp"
    ];
    rules = [
      {
        "@priority" = 32767;
        reject = { };
      }
    ];
  };

  environment.systemPackages = with pkgs; [
    dnsmasq
    vulkan-tools

    # El lanzador del menú debe usar el envoltorio para levantar la red NAT.
    # Prioridad 1 para pisar el .desktop que instala el paquete virt-manager.
    (
      (pkgs.writeTextDir "share/applications/virt-manager.desktop" ''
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
      '').overrideAttrs
        (old: {
          meta = (old.meta or { }) // {
            priority = 1;
          };
        })
    )

    (writeScriptBin "virt-manager-net" ''
      #!/usr/bin/env bash
      # Envoltorio: inicia la red predeterminada al abrir virt-manager y la detiene al cerrar.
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
      # Solo destruye si este envoltorio la inició.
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
}
