{
  lib,
  ...
}:

{
  # WARP: su chequeo DNS interno (connectivity-check.warp-svc.) solo lo responde
  # su proxy en 127.0.2.2; "resolve" primero lo manda al DNS del router y falla.
  system.nssDatabases.hosts = lib.mkForce [
    "files"
    "dns"
    "mymachines"
    "resolve"
    "myhostname"
  ];

  networking = {
    wireguard.enable = true;
    # Permisos seguros y nombre corto (límite de 15 caracteres en interfaz)
    #   chmod 600 ~/.config/vpn/nixos-wg-US-FREE-72.conf && cp ~/.config/vpn/nixos-wg-US-FREE-72.conf ~/.config/vpn/pvpn-us72.conf
    # Importar Proton VPN en NetworkManager
    #   nmcli connection import type wireguard file ~/.config/vpn/pvpn-us72.conf
    #  Quitar autocononexión
    #   nmcli connection modify pvpn-us72 connection.autoconnect no
    networkmanager = {
      wifi.scanRandMacAddress = true;
      wifi.macAddress = "random";
      dns = "systemd-resolved";
    };

    nftables.enable = true;

    firewall = {
      allowPing = false;
      # checkReversePath no funciona correctamente con firewalld (nixpkgs #482438).
      # Se configura rp_filter=2 (loose) vía sysctl abajo.
    };
  };

  boot.kernel.sysctl = {
    # Ignorar redirecciones ICMP: evita que alguien en una wifi pública desvíe tu tráfico
    "net.ipv4.conf.all.accept_redirects" = false;
    "net.ipv4.conf.default.accept_redirects" = false;
    "net.ipv6.conf.all.accept_redirects" = false;
    "net.ipv6.conf.default.accept_redirects" = false;
    # rp_filter=2 (loose): necesario al alternar entre WARP y WireGuard
    # para evitar bloqueos de tráfico legítimo. firewalld no mapea bien
    # networking.firewall.checkReversePath (nixpkgs #482438).
    # firewalld también define rp_filter=1; usamos mkForce para priorizar loose.
    "net.ipv4.conf.all.rp_filter" = lib.mkForce 2;
    "net.ipv4.conf.default.rp_filter" = lib.mkForce 2;
  };

  services = {
    firewalld = {
      enable = true;
      settings.DefaultZone = "drop"; # Redes nuevas o públicas: todo lo entrante se descarta (zona "drop").
    };

    cloudflare-warp.enable = true;
    # --- WARP: Configuración ---
    #   warp-cli registration new
    #   warp-cli tunnel protocol set WireGuard && warp-cli mode warp
    # Para que no choque con el VPN:
    #   warp-cli trusted ethernet enable

    resolved = {
      enable = true;
      settings.Resolve = {
        LLMNR = "false";
        DNSSEC = "allow-downgrade";
        DNSOverTLS = "opportunistic";
        FallbackDNS = [
          "1.1.1.1"
          "9.9.9.9"
        ];
      };
    };
  };

  # WARP loguea DEBUG cada pocos segundos aunque esté desconectado. systemd
  # descarta esos mensajes del journal salvo warning o superior.
  systemd.services.cloudflare-warp.serviceConfig.LogLevelMax = "warning";

  # Funciones fish de red para todos los usuarios gestionados por home-manager.
  # La configuración manual de WARP está documentada arriba.
  home-manager.sharedModules = [
    {
      programs.fish.functions = {
        # nmcli -t escapa ':' como '\:' en los nombres; separar por el sufijo
        # de tipo evita cortar un nombre que ya contiene ':'.
        _wifi_active_connection = {
          description = "Nombre de la conexión WiFi activa, sin ambigüedad de ':'";
          body = ''
            nmcli -t -f NAME,TYPE connection show --active |
              string match -r '.*:802-11-wireless$' |
              string replace -r ':802-11-wireless$' "" |
              string replace -a '\:' ':' |
              head -1
          '';
        };

        _wifi_reconnect = {
          description = "Baja y vuelve a subir una conexión, con un reintento";
          body = ''
            set -l conn $argv[1]
            nmcli connection down "$conn"
            if nmcli connection up "$conn"
              return 0
            end
            nmcli connection up "$conn"
            or begin
              echo "ERROR: no se pudo reactivar '$conn'" >&2
              return 1
            end
          '';
        };

        net_trust = {
          description = "Marcar red WiFi actual como SEGURA (firewalld + WARP + MAC permanente)";
          body = ''
            set -l conn (_wifi_active_connection)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l ssid (nmcli -g 802-11-wireless.ssid connection show "$conn" | head -1)
            echo "▸ Marcando '"$conn"' como SEGURA (nixos-fw-default + MAC permanente)..."
            nmcli connection modify "$conn" connection.zone nixos-fw-default
            or return 1
            nmcli connection modify "$conn" 802-11-wireless.cloned-mac-address permanent
            or return 1
            if not _wifi_reconnect "$conn"
              return 1
            end
            echo "✓ '"$conn"' ahora es SEGURA"
            echo "  Zona: nixos-fw-default"
            echo "  MAC: permanente (aleatorización desactivada)"
            firewall-cmd --get-active-zones
            if command -q warp-cli
              warp-cli trusted ssid add "$ssid"; and echo "  WARP: '$ssid' marcada como confiable (requiere warp-cli connect)"; or echo "  WARP: no se pudo agregar '$ssid'"
            end
          '';
        };

        net_untrust = {
          description = "Marcar red WiFi actual como INSEGURA (firewalld + WARP + MAC aleatoria)";
          body = ''
            set -l conn (_wifi_active_connection)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l ssid (nmcli -g 802-11-wireless.ssid connection show "$conn" | head -1)
            echo "▸ Marcando '"$conn"' como INSEGURA (drop + MAC aleatoria)..."
            nmcli connection modify "$conn" connection.zone ""
            or return 1
            nmcli connection modify "$conn" 802-11-wireless.cloned-mac-address ""
            or return 1
            if not _wifi_reconnect "$conn"
              return 1
            end
            echo "✓ '"$conn"' ahora es INSEGURA"
            echo "  Zona: drop (pública)"
            echo "  MAC: aleatoria (aleatorización activada)"
            firewall-cmd --get-active-zones
            if command -q warp-cli
              warp-cli trusted ssid remove "$ssid"; and echo "  WARP: '$ssid' quitada de redes confiables"; or echo "  WARP: no se pudo quitar '$ssid'"
            end
          '';
        };

        net_zone = {
          description = "Mostrar zona de firewalld y estado MAC de la red WiFi actual";
          body = ''
            set -l conn (_wifi_active_connection)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l zone (nmcli -g connection.zone connection show "$conn")
            set -l mac_mode (nmcli -g 802-11-wireless.cloned-mac-address connection show "$conn")
            echo "Conexión: $conn"
            echo "Zona firewalld: $zone"
            if test "$mac_mode" = "permanent"
              echo "MAC: permanente"
            else
              echo "MAC: aleatoria (global)"
            end
            firewall-cmd --get-active-zones
          '';
        };
      };
    }
  ];
}
