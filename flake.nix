{
  description = "NixOS config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-colors.url = "github:misterio77/nix-colors";
    hyprland = {
      url = "github:hyprwm/Hyprland";
    };
    hardware.url = "github:nixos/nixos-hardware/master";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins";
      inputs.hyprland.follows = "hyprland";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      globalModules = [
        ./modules/nixos/common
      ];
    in
    {
      nixosConfigurations = {
        #=========================================================#
        # System Configs
        #=========================================================#
        default = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
	        modules = globalModules ++ [
	          ./hosts/default/configuration.nix
            inputs.home-manager.nixosModules.default
	        ];
	      };
        installerIso = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/iso-default.nix
            ./hosts/isoimage/configuration.nix
          ];
        };
        #=========================================================#
        # Users
        #=========================================================#
        capps = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/capps-default.nix
            ./hosts/capps/configuration.nix 
            inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
          ];
        };
        beanest = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/beanest-default.nix
            ./hosts/beanest/configuration.nix 
            inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
          ];
        };
        capps-laptop = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/capps-default.nix
            {
              device = "-laptop";
            }
            ./hosts/capps-laptop/configuration.nix
            inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
          ];
        };
        ozy = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/ozy-pc.nix
            ./hosts/ozy/configuration.nix
            inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
          ];
        };
	      ozy-laptop = nixpkgs.lib.nixosSystem {
	        specialArgs = { inherit inputs; };
	        modules = globalModules ++ [
            ./options/ozy-default.nix
            {
              device = "-laptop";
              font.size = 11;
            }
	          ./hosts/ozy-laptop/configuration.nix
	          inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
	        ];
        };
        spysi = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/spysi-default.nix
            ./hosts/spysi/configuration.nix 
            inputs.home-manager.nixosModules.default
            inputs.stylix.nixosModules.stylix
          ];
        };
        #=========================================================#
        # Servers
        #=========================================================#
        admin-PowerEdge-720 = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = globalModules ++ [
            ./options/server-poweredge-720.nix
            {
              device = "-poweredge-720";
            }
	    ./hosts/server-poweredge-720/configuration.nix
            inputs.home-manager.nixosModules.default
          ];
        };
      };
    };
}
