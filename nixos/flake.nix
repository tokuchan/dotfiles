{
  description= "NixOS configuration";

  inputs= {
    nixpkgs.url= "github:NixOS/nixpkgs/nixos-25.11";
    # If you want to track your current release instead, use e.g.:
    # nixpkgs.url= "github:NixOS/nixpkgs/nixos-24.11";

    home-manager = {
      url ="github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows ="nixpkgs";
    };

    spacemacs = {
      url= "git+https://github.com/syl20bnr/spacemacs.git?ref=develop";
      flake = false;
    };
    unstable = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Personal dotfiles repository for home-manager
    dotfiles = {
      url = "git@github.com:tokuchan/dotfiles.git";
      flake = false;
    };
    # AstroNvim template repository
    astroNvimTemplate = {
      url = "https://github.com/AstroNvim/template.git";
      flake = false;
    };
  };

  outputs= { self, nixpkgs, home-manager, spacemacs, unstable, dotfiles, astroNvimTemplate, ... }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs { inherit system; };
    unstablePkgs = import unstable { inherit system; };
  in {
    packages.${system}.westinghouse-whtp203e-cups-driver =
      pkgs.callPackage ./pkgs/westinghouse-whtp203e {
        driverUrl = "https://cdn.shopify.com/s/files/1/0609/7204/0349/files/Westinghouse_Linux_driver.deb";
        driverSha256 = "sha256-u6bCem/V+WQ4n5k6D05hRARkkWnWyIDI07VFJrXgmuY=";
      };

    nixosConfigurations.Asgard= nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit home-manager spacemacs; };
      modules= [
        ./hosts/Asgard/configuration.nix
        home-manager.nixosModules.home-manager
      ];
    };
    homeConfigurations = {
      Asgard = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {
          unstable = unstablePkgs;
          spacemacs = spacemacs;
          dotfiles = dotfiles;
          astroNvimTemplate = astroNvimTemplate;
        };
        modules = [ ./hosts/Asgard/home.nix ];
      };
    };
  };
}

