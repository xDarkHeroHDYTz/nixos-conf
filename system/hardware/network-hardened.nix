{ lib, ... }:

{
  # WARP: su check DNS interno (connectivity-check.warp-svc.) solo lo responde
  # su proxy en 127.0.2.2; "resolve" primero lo manda al DNS del router y falla.
  system.nssDatabases.hosts = lib.mkForce [ "files" "dns" "mymachines" "resolve" "myhostname" ];

  networking = {
    wireguard.enable = true;
    # Permisos seguros y nombre corto (límite de 15 caracteres en interfaz)
    #   chmod 600 ~/.config/vpn/nixos-wg-US-FREE-72.conf && cp ~/.config/vpn/nixos-wg-US-FREE-72.conf ~/.config/vpn/pvpn-us72.conf
    # Importar Proton VPN en NetworkManager
    #   nmcli connection import type wireguard file ~/.config/vpn/pvpn-us72.conf
    #  Quitar autoconnect
    #   nmcli connection modify pvpn-us72 connection.autoconnect no
    networkmanager = {
      wifi.scanRandMacAddress = true;
      wifi.macAddress = "random";
      dns = "systemd-resolved";
    };

    nftables.enable = true;

    firewall = {
      allowPing = false;
      checkReversePath = "loose"; # "loose" evita bloqueos al alternar entre WARP y túneles WireGuard
    };
  };

  boot.kernel.sysctl = {
    # Ignorar redirecciones ICMP: evita que alguien en una wifi pública desvíe tu tráfico
    "net.ipv4.conf.all.accept_redirects" = false;
    "net.ipv4.conf.default.accept_redirects" = false;
    "net.ipv6.conf.all.accept_redirects" = false;
    "net.ipv6.conf.default.accept_redirects" = false;
  };

  services = {
    firewalld = {
      enable = true;
      settings.DefaultZone = "drop"; # Redes nuevas o públicas: todo lo entrante se descarta (zona "drop").
    };
    # --- Marcar una red como segura / quitarla (ejecutar cada comando por separado) ---
    # Marcar como segura:
    #   nmcli connection modify "NOMBRE_WIFI" connection.zone nixos-fw-default
    # Quitar (vuelve a pública):
    #   nmcli connection modify "NOMBRE_WIFI" connection.zone ""
    # Aplicar el cambio (en fish; en bash usa ";" en vez de "; and"):
    #   nmcli connection down "NOMBRE_WIFI"; and nmcli connection up "NOMBRE_WIFI"
    # Comprobar (la red segura debe estar en nixos-fw-default; las demás en drop):
    #   sudo firewall-cmd --get-active-zones

    cloudflare-warp.enable = true;
    # --- WARP: Setup y red de confianza ---
    # Setup
    #   warp-cli registration new
    #   warp-cli tunnel protocol set WireGuard && warp-cli mode warp
    # Para que no choque con el VPN
    #   warp-cli trusted ethernet enable
    # Agregar red de confianza (usa el nombre real de la red, el SSID):
    #   warp-cli trusted ssid add "NOMBRE_WIFI"
    # Quitarla:
    #   warp-cli trusted ssid remove "NOMBRE_WIFI"
    # Nota: WARP tiene que estar conectado (warp-cli connect) para que la regla se aplique.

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

  # Funciones fish de red para todos los usuarios gestionados por home-manager.
  # El setup manual de WARP está documentado arriba.
  home-manager.sharedModules = [
    {
      programs.fish.functions = {
        net_trust = {
          description = "Marcar red WiFi actual como SEGURA (firewalld + WARP + MAC permanente)";
          body = ''
            set -l conn (nmcli -t -f NAME,TYPE connection show --active | grep ':802-11-wireless' | cut -d: -f1 | head -1)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l ssid (nmcli -g 802-11-wireless.ssid connection show "$conn" | head -1)
            echo "▸ Marcando '"$conn"' como SEGURA (trusted + MAC permanente)..."
            nmcli connection modify "$conn" connection.zone nixos-fw-default
            nmcli connection modify "$conn" 802-11-wireless.cloned-mac-address permanent
            nmcli connection modify "$conn" wifi.mac-address-randomization 0
            nmcli connection down "$conn"; and nmcli connection up "$conn"
            echo "✓ '"$conn"' ahora es SEGURA"
            echo "  Zona: nixos-fw-default (trusted)"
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
            set -l conn (nmcli -t -f NAME,TYPE connection show --active | grep ':802-11-wireless' | cut -d: -f1 | head -1)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l ssid (nmcli -g 802-11-wireless.ssid connection show "$conn" | head -1)
            echo "▸ Marcando '"$conn"' como INSEGURA (drop + MAC aleatoria)..."
            nmcli connection modify "$conn" connection.zone ""
            nmcli connection modify "$conn" 802-11-wireless.cloned-mac-address ""
            nmcli connection modify "$conn" wifi.mac-address-randomization 1
            nmcli connection down "$conn"; and nmcli connection up "$conn"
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
            set -l conn (nmcli -t -f NAME,TYPE connection show --active | grep ':802-11-wireless' | cut -d: -f1 | head -1)
            if test -z "$conn"
              echo "No hay conexión WiFi activa"
              return 1
            end
            set -l zone (nmcli -g connection.zone connection show "$conn")
            set -l mac_mode (nmcli -g 802-11-wireless.cloned-mac-address connection show "$conn")
            set -l rand_mode (nmcli -g wifi.mac-address-randomization connection show "$conn")
            echo "Conexión: "$conn
            echo "Zona firewalld: "$zone
            if test "$mac_mode" = "permanent"
              echo "MAC: permanente (aleatorización: "$rand_mode")"
            else
              echo "MAC: aleatoria (aleatorización: "$rand_mode")"
            end
            firewall-cmd --get-active-zones
          '';
        };
      };
    }
  ];
}
