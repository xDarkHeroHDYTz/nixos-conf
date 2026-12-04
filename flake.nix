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

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fijado al commit del módulo de Home Manager probado con el paquete
    # Noctalia 5.6 de nixpkgs. Si lo actualizás, revisá la API de los plugins:
    # `noctalia config validate` solo avisa y no falla.
    noctalia = {
      url = "github:noctalia-dev/noctalia/8edd53891a96a290d8ee4a0fc0e9ae610477ccf2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Repos de plugins de Noctalia, fijados en flake.lock. El commit oficial es
    # el último con wallhaven en la API 43 (Noctalia 5.6 soporta hasta la 56).
    noctalia-plugins-official = {
      url = "github:noctalia-dev/official-plugins/bd4d5dc1bf674e7da013515fe2b9dc55b2cfb44f";
      flake = false;
    };

    noctalia-plugins-community = {
      url = "github:noctalia-dev/community-plugins/2820fad7a6b178df0141947f24242d94459d36c5";
      flake = false;
    };

    artcraft = {
      url = "github:Hy4ri/artcraft-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak.url = "github:gmodena/nix-flatpak";
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      ...
    }:
    let
      # builtins.currentSystem no está disponible en evaluación de flake;
      # el warning de deprecación es solo cosmético.
      system = "x86_64-linux";

      # Backup para apps que todavía no andan en nixpkgs-unstable.
      pkgs-stable = import inputs.nixpkgs-stable {
        inherit system;
        config.allowUnfree = true;
      };

      mkSystem =
        configurationPath:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs pkgs-stable; };
          modules = [
            { nixpkgs.hostPlatform = system; }

            configurationPath

            inputs.chaotic.nixosModules.default
            inputs.lanzaboote.nixosModules.lanzaboote
            inputs.stylix.nixosModules.stylix
            inputs.nix-flatpak.nixosModules.nix-flatpak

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
    in
    {
      nixosConfigurations = {
        pc = mkSystem ./hosts/pc/configuration.nix;
        laptop = mkSystem ./hosts/laptop/configuration.nix;
        ally = mkSystem ./hosts/ally/configuration.nix;
      };

      packages.${system} = {
        statix = nixpkgs.legacyPackages.${system}.statix;
        deadnix = nixpkgs.legacyPackages.${system}.deadnix;
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}
