{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;
    # Paquete cacheado de nixpkgs; evita compilar el que trae el flake.
    package = pkgs.noctalia;
    systemd.enable = true;
  };

  # Noctalia lee y fusiona todos los *.toml de su carpeta de config: el secreto
  # vive en un archivo propio renderizado por sops, nunca en el store.
  sops.templates."noctalia-wallhaven.toml" = {
    path = "${config.xdg.configHome}/noctalia/wallhaven.toml";
    content = ''
      [plugin_settings."noctalia/wallhaven"]
      api_key = "${config.sops.placeholder.wallhaven_api_key}"
    '';
  };

  systemd.user.services.noctalia = {
    Unit = {
      BindsTo = lib.mkForce [ "niri.service" ];
      PartOf = lib.mkForce [ "niri.service" ];
      After = lib.mkForce [ "niri.service" ];
    };
    Install = {
      WantedBy = lib.mkForce [ "niri.service" ];
    };
  };
}
