{
  lib,
  pkgs,
  ...
}:

let
  port = 8888;

  settings = {
    use_default_settings = true;
    server = {
      bind_address = "127.0.0.1";
      inherit port;
      secret_key = "$SEARX_SECRET_KEY";
    };
    search.formats = [
      "html"
      "json"
    ];
  };
in
{
  services.searx = {
    enable = true;
    environmentFile = "/run/searx/secrets.env";
    inherit settings;
  };

  # searx-init es oneshot con RemainAfterExit: reiniciar searx no vuelve a
  # generar /run/searx/secrets.env. La dependencia directa hace que systemd
  # arranque searx-secret si el archivo falta.
  systemd.services.searx = {
    requires = lib.mkAfter [ "searx-secret.service" ];
    after = lib.mkAfter [ "searx-secret.service" ];
  };

  # El módulo oficial ya define el unit endurecido de SearXNG. Solo falta
  # generar la clave en runtime: se guarda en /var/lib/searx y se publica en
  # /run para que searx-init la use al renderizar settings.yml.
  systemd.services.searx-secret = {
    description = "Generate SearXNG secret key";

    serviceConfig = {
      Type = "oneshot";
      User = "searx";
      StateDirectory = "searx";
      StateDirectoryMode = "0700";
      RuntimeDirectory = "searx";
      RuntimeDirectoryMode = "0750";
      RuntimeDirectoryPreserve = "yes";
    };

    script = ''
      set -euo pipefail
      umask 077
      key_file="$STATE_DIRECTORY/secret_key"
      if [ ! -s "$key_file" ]; then
        ${lib.getExe pkgs.openssl} rand -hex 32 > "$key_file"
      fi
      printf 'SEARX_SECRET_KEY=%s\n' "$(cat "$key_file")" > "$RUNTIME_DIRECTORY/secrets.env"
    '';
  };

  systemd.services.searx-init = {
    requires = [ "searx-secret.service" ];
    after = [ "searx-secret.service" ];
  };
}
