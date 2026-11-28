{ config, lib, pkgs, ... }:

{
  services.openssh = {
    enable = true;
    settings = {
      # Seguridad básica
      PermitRootLogin = "no";
      PasswordAuthentication = true;  # Permitir password para acceso inicial
      PubkeyAuthentication = true;
      AuthorizedKeysFile = ".ssh/authorized_keys";

      # Configuración de conexiones
      MaxAuthTries = 3;
      MaxSessions = 10;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;
      LoginGraceTime = 60;

      # Logging
      SyslogFacility = "AUTH";
      LogLevel = "INFO";

      # Subsystems
      Subsystem = "sftp internal-sftp";

      # Hardening
      X11Forwarding = false;
      AllowAgentForwarding = false;
      AllowTcpForwarding = false;
      PermitTunnel = "no";
      DebrisBanner = "none";

      # Ciphers y algoritmos modernos (listas)
      Ciphers = [
        "chacha20-poly1305@openssh.com"
        "aes256-gcm@openssh.com"
        "aes128-gcm@openssh.com"
        "aes256-ctr"
        "aes192-ctr"
        "aes128-ctr"
      ];
      Macs = [
        "hmac-sha2-256-etm@openssh.com"
        "hmac-sha2-512-etm@openssh.com"
        "umac-128-etm@openssh.com"
        "hmac-sha2-256"
        "hmac-sha2-512"
      ];
      KexAlgorithms = [
        "curve25519-sha256"
        "curve25519-sha256@libssh.org"
        "diffie-hellman-group16-sha512"
        "diffie-hellman-group18-sha512"
      ];
    };

    # Firewall
    openFirewall = true;

    # Generar host keys automáticamente si no existen
    hostKeys = [
      {
        type = "ed25519";
        path = "/etc/ssh/ssh_host_ed25519_key";
      }
      {
        type = "rsa";
        bits = 3072;
        path = "/etc/ssh/ssh_host_rsa_key";
      }
    ];

    # Configuración extra para acceso inicial sin llaves
    extraConfig = ''
      # Permitir acceso temporal por password para primer boot
      # Cambiar a "no" después de configurar llaves SSH
      PasswordAuthentication yes
      PubkeyAuthentication yes
    '';
  };

  # Asegurar que el usuario tenga directorio .ssh
  users.users.lisandro = {
    openssh = {
      authorizedKeys.keys = [
        # Las llaves se agregan via authorized_keys file o deployment
      ];
    };
  };

  # Systemd override para asegurar que SSH inicie temprano
  systemd.services.sshd.serviceConfig = {
    Wants = [ "network-online.target" ];
    After = [ "network-online.target" ];
  };
}