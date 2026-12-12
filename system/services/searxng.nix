{
  config,
  inputs,
  ...
}:

{
  # --- SERVICIO SEARXNG ---
  # sops-nix a nivel sistema: el secreto vive en home/secrets/secrets.yaml,
  # pero el servicio searx corre como usuario del sistema.
  imports = [ inputs.sops-nix.nixosModules.sops ];

  sops = {
    defaultSopsFile = ./../../home/secrets/secrets.yaml;
    # Misma llave age que home-manager (home/secrets/secrets.nix).
    # Usuario principal definido en system.primaryUser (derivado del archivo home).
    age.keyFile = let
      user = config.system.primaryUser;
    in if user == null
       then throw "system.primaryUser debe estar definido para searxng (age.keyFile)"
       else "${config.users.users.${user}.home}/.config/sops/age/keys.txt";
    secrets."searx_secret_key" = {
      owner = "searx";
      mode = "0400";
    };
    templates."searx.env" = {
      content = "SEARX_SECRET_KEY=${config.sops.placeholder."searx_secret_key"}\n";
      owner = "searx";
      mode = "0400";
    };
  };
  services.searx = {
    enable = true;
    environmentFile = config.sops.templates."searx.env".path;
    settings = {
      server = {
        bind_address = "127.0.0.1";
        port = 8888;
        # envsubst lo sustituye desde searx.env al iniciar searx-init.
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
}
