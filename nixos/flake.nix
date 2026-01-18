{
  description= "NixOS configuration";

  inputs= {
    nixpkgs.url= "github:NixOS/nixpkgs/nixos-unstable";
    # If you want to track your current release instead, use e.g.:
    # nixpkgs.url= "github:NixOS/nixpkgs/nixos-24.11";
  };

  outputs= { self, nixpkgs, ... }:
  let
    system= "x86_64-linux";
    pkgs= import nixpkgs { inherit system; };
  in {
    packages.${system}.westinghouse-whtp203e-cups-driver =
      pkgs.callPackage ./pkgs/westinghouse-whtp203e {
        driverUrl = "https://cdn.shopify.com/s/files/1/0609/7204/0349/files/Westinghouse_Linux_driver.deb";
        driverSha256 = "sha256-u6bCem/V+WQ4n5k6D05hRARkkWnWyIDI07VFJrXgmuY=";
      };

    nixosConfigurations.Asgard= nixpkgs.lib.nixosSystem {
      inherit system;
      modules= [
        ./hosts/Asgard/configuration.nix
      ];
    };
  };
}

