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
    "d /var/lib/libvirt/qemu/networks/autostart 0755 root root -"
    "L+ /var/lib/libvirt/qemu/networks/autostart/default.xml - - - - /var/lib/libvirt/qemu/networks/default.xml"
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
  ];
}
