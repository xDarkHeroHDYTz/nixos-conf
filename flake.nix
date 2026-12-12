{
  description = "Mi NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fijado en el último commit con wallhaven 1.4.1 (API 43): 1.6.0 usa la
    # API 59 y Noctalia 5.6 la ignora. Quitar la fijación cuando nixpkgs traiga API 59+.
    noctalia-plugins-official = {
      url = "github:noctalia-dev/official-plugins/bd4d5dc1bf674e7da013515fe2b9dc55b2cfb44f";
      flake = false;
    };

    # Sigue main; flake.lock fija el commit.
    noctalia-plugins-community = {
      url = "github:noctalia-dev/community-plugins";
      flake = false;
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    artcraft = {
      url = "github:Hy4ri/artcraft-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:nix-community/nixvim";

    nix-flatpak.url = "github:gmodena/nix-flatpak";
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      ...
    }:
    let
      # Backup para apps que todavía no andan en nixpkgs-unstable.
      pkgs-stable = import inputs.nixpkgs-stable {
        system = "x86_64-linux";
        config.allowUnfree = true;
      };

      mkSystem =
        configurationPath:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs pkgs-stable; };
          modules = [
            {
              nixpkgs.hostPlatform = {
                system = "x86_64-linux";
              };
            }

            configurationPath

            inputs.chaotic.nixosModules.default
            inputs.lanzaboote.nixosModules.lanzaboote
            inputs.stylix.nixosModules.stylix
            inputs.nix-flatpak.nixosModules.nix-flatpak
            inputs.nix-index-database.nixosModules.default

            home-manager.nixosModules.home-manager

            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";

                extraSpecialArgs = {
                  inherit inputs pkgs-stable;
                };
              };
            }
          ];
        };

      nixosConfigurations = {
        pc = mkSystem ./hosts/pc/configuration.nix;
        laptop = mkSystem ./hosts/laptop/configuration.nix;
        ally = mkSystem ./hosts/ally/configuration.nix;
      };
    in
    {
      inherit nixosConfigurations;

      packages.x86_64-linux = {
        statix = nixpkgs.legacyPackages.x86_64-linux.statix;
        deadnix = nixpkgs.legacyPackages.x86_64-linux.deadnix;
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-rfc-style;
    };
}
