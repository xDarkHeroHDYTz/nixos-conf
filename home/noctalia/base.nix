{
  config,
  pkgs,
  ...
}:

let
  # obs-control necesita websocket-client; wallhaven usa el mismo python3.
  python = pkgs.python3.withPackages (ps: [ ps.websocket-client ]);
in
{
  programs.noctalia = {
    enable = true;
    # Paquete precompilado de nixpkgs (evita compilar Noctalia).
    package = pkgs.noctalia;
  };

  # Dependencias runtime de plugins de Noctalia. El módulo HM todavía no expone
  # extraPackages, así que van al perfil para que las vea Noctalia.
  # wlr-randr lo usan los hooks de batería y el panel de displays; wl-mirror
  # permite duplicar pantalla desde display-manager.
  home.packages = [
    python
    pkgs.imagemagick
    pkgs.wl-mirror
    pkgs.wlr-randr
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
}
