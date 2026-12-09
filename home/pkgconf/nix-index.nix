{
  inputs,
  ...
}:

{
  # nix-index-database: base de datos de programas disponibles en nixpkgs
  # comma: ejecutar binarios sin instalarlos anteponiendo ","
  # Ejemplo: , nmap -sS 192.168.1.0/24
  imports = [
    inputs.nix-index-database.homeModules.default
  ];

  programs.nix-index-database.comma.enable = true;
}
