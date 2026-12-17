{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.noctalia = {
    enable = true;
    # Paquete precompilado de nixpkgs (evita compilar Noctalia).
    package = pkgs.noctalia;
    systemd.enable = true;
  };

  # Dependencias runtime de wallhaven 1.6.0. El módulo HM todavía no expone
  # extraPackages, así que van al perfil para que las vea el servicio systemd.
  home.packages = [
    pkgs.python3
    pkgs.imagemagick
  ];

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
