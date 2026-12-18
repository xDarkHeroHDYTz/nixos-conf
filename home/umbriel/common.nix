{
  config,
  lib,
  pkgs,
  ...
}:

let
  toml = pkgs.formats.toml { };
  groups = config.programs.umbriel.keybindGroups;
  keybinds = lib.foldl' (acc: group: acc // group.keybinds) { } groups;
  assignments = lib.listToAttrs (
    lib.concatMap (
      group: map (chord: lib.nameValuePair chord group.name) (builtins.attrNames group.keybinds)
    ) groups
  );
  groupMarker =
    "# Umbriel Config GUI keybind groups: "
    + builtins.toJSON {
      groups = map (group: group.name) groups;
      inherit assignments;
    };
in
{
  imports = [
    ./aesthetics.nix
    ./inputs.nix
    ./keybindings.nix
  ];

  # nixpkgs trae el módulo NixOS de Umbriel, pero no uno de Home Manager.
  options.programs.umbriel = {
    settings = lib.mkOption {
      inherit (toml) type;
      default = { };
      description = "Configuración de Umbriel (config.toml).";
    };

    keybindGroups = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            name = lib.mkOption { type = lib.types.str; };
            keybinds = lib.mkOption { type = lib.types.attrsOf lib.types.anything; };
          };
        }
      );
      default = [ ];
      description = "Bindings agrupados para el panel de umbriel-keybinds.";
    };
  };

  config = {
    programs.umbriel.settings.keybinds = keybinds;

    # El panel de umbriel-keybinds lee los grupos de este comentario; el
    # generador TOML no conserva comentarios, así que se agrega al final.
    xdg.configFile."umbriel/config.toml".source = pkgs.concatText "umbriel-config.toml" [
      (toml.generate "umbriel-config.toml" config.programs.umbriel.settings)
      (pkgs.writeText "umbriel-keybind-groups" "${groupMarker}\n")
    ];
  };
}
