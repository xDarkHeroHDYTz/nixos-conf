{
  ...
}:

{
  # Carpeta compartida con las VMs Windows por SMB sobre la red NAT de libvirt.
  # Windows la monta como unidad de red; no requiere drivers ni WinFsp.
  systemd.tmpfiles.rules = [
    "d /home/lisandro/Compartido 0755 lisandro users -"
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
        path = "/home/lisandro/Compartido";
        comment = "Archivos entre NixOS y Windows";
        browseable = "yes";
        "read only" = "no";
        "valid users" = "lisandro";
        # Los archivos creados desde Windows quedan como lisandro:users.
        "force user" = "lisandro";
        "force group" = "users";
        "create mask" = "0644";
        "directory mask" = "0755";
      };
    };
  };

  # 445 solo en la interfaz de la red NAT; el resto de interfaces sigue cerrado.
  networking.firewall.interfaces.virbr0.allowedTCPPorts = [ 445 ];
}
