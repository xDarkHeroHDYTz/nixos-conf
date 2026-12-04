_:

{
  services.openssh = {
    enable = true;
    settings = {
      # Seguridad básica
      PermitRootLogin = "no";
      # Solo con clave: no hay contraseña que adivinar desde la LAN.
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PubkeyAuthentication = true;
      AuthorizedKeysFile = ".ssh/authorized_keys";

      # Configuración de conexiones
      MaxAuthTries = 3;
      MaxSessions = 10;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;
      LoginGraceTime = 60;

      # Registro
      SyslogFacility = "AUTH";
      LogLevel = "INFO";

      # Subsistemas
      Subsystem = "sftp internal-sftp";

      # Endurecimiento
      X11Forwarding = false;
      AllowAgentForwarding = false;
      AllowTcpForwarding = false;
      PermitTunnel = "no";

      # Cifrados y algoritmos modernos (listas)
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
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512@openssh.com"
        "curve25519-sha256"
        "curve25519-sha256@libssh.org"
        "diffie-hellman-group16-sha512"
        "diffie-hellman-group18-sha512"
      ];
    };

    # Firewall
    openFirewall = true;

    # Generar claves de host automáticamente si no existen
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
  };

  # Llave de la PC que usa deploy-ally.sh; agregar aquí otras llaves reales.
  users.users.lisandro = {
    openssh = {
      authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINo6RiROXHJSqhykGtLSjmvqw400GK2VPMbBfjyZtPGL lisandro@pc"
      ];
    };
  };

  # Systemd override para asegurar que SSH inicie temprano
  systemd.services.sshd.serviceConfig = {
    Wants = [ "network-online.target" ];
    After = [ "network-online.target" ];
  };
}
