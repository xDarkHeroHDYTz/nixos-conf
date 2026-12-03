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
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      # builtins.currentSystem no está disponible en evaluación de flake;
      # el warning de deprecación es solo cosmético.
      system = "x86_64-linux";

      pkgs-stable = import inputs.nixpkgs-stable {
        inherit system;
        config.allowUnfree = true;
      };

      # Sin overlay de gamescope: evita recompilar desde fuente en el dispositivo móvil.
      # El shader se instala en runtime vía systemd-tmpfiles (ver steam-session.nix).
      gamescopeOverlay = final: prev: { };

      mkSystem =
        configurationPath:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs pkgs-stable; };
          modules = [
            { nixpkgs.hostPlatform = system; }

            configurationPath

            {
              nixpkgs.overlays = [
                gamescopeOverlay
              ];
            }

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
        default = self.nixosConfigurations.pc;
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}
