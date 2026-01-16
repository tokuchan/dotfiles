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
  in {
    nixosConfigurations.Asgard= nixpkgs.lib.nixosSystem {
      inherit system;
      modules= [
        ./hosts/Asgard/configuration.nix
      ];
    };
  };
}

