{
  config,
  lib,
  pkgs,
  ...
}:

let
  # secret_key determinística por hostname (build time)
  secretKey = lib.substring 0 43 (
    lib.hashString "sha256" ("searxng-salt-" + config.networking.hostName)
  );
  # environmentFile para el servicio principal (searx)
  envFile = pkgs.writeText "searx-env" "SEARX_SECRET_KEY=${secretKey}\n";
in
{
  # --- SERVICIO SEARXNG ---
  # secret_key generada en build time (determinística por hostname).
  # Se pasa via environmentFile (pkgs.writeText) para que envsubst la inyecte en settings.yml
  # Workaround: el módulo searx no propaga EnvironmentFile a searx-init,
  # inyectamos la variable directo en el unit file.

  services.searx = {
    enable = true;
    environmentFile = envFile;
    settings = {
      server = {
        bind_address = "127.0.0.1";
        port = 8888;
        secret_key = "$SEARX_SECRET_KEY";
      };
      search = {
        formats = [
          "html"
          "json"
        ];
      };
    };
  };

  # Workaround: inyectar SEARX_SECRET_KEY a searx-init para envsubst
  systemd.services.searx-init.environment.SEARX_SECRET_KEY = secretKey;
}
