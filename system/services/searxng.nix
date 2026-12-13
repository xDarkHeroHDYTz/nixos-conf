{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Clave determinística por hostname; no requiere un secreto cifrado.
  secretKey = lib.substring 0 43 (
    lib.hashString "sha256" ("searxng-salt-" + config.networking.hostName)
  );
  envFile = pkgs.writeText "searx-env" "SEARX_SECRET_KEY=${secretKey}\n";
in
{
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

  # El módulo searx no propaga environmentFile a searx-init; se inyecta la
  # clave en su unidad para que envsubst la resuelva al generar settings.yml.
  systemd.services.searx-init.environment.SEARX_SECRET_KEY = secretKey;
}
