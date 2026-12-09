{
  inputs,
  ...
}:
{
  # harmonia: servidor de caché binario HTTP (zstd, TLS, rangos HTTP)
  # Expone /nix/store de PC para laptop y ally
  # Llaves de firma gestionadas por sops-nix en /run/secrets/
  # Opciones bajo services.harmonia-dev.cache.*
  imports = [ inputs.harmonia.nixosModules.harmonia ];

  services.harmonia-dev = {
    cache = {
      enable = true;
      # Puerto 5000 por defecto (bind = "[::]:5000")
      # Llaves de firma gestionadas por sops-nix
      signKeyPaths = [
        "/run/secrets/harmonia-signing-key"
      ];
      settings = {
        # Configuración adicional si se necesita
        # workers = 4;
        # max_connection_rate = 256;
        # priority = 50;
      };
    };
    gc = {
      enable = true;
      automatic = true;
      deleteOlderThan = "30d";
      ensureFree = "20%";
    };
    # daemon.enable = false;  # Opcional: protocolo daemon de Nix
  };

  # Requiere openssh habilitado con llaves SSH declarativas
  # Ver system/services/openssh.nix
}
