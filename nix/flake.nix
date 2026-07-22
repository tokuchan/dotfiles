# Contents
# (Search for the boxed numbers to find the unique TOC entry)
#
# [34] Inputs
# [37] Outputs & Parameters #
{
  description= "NixOS configuration";

# #############
# [34] Inputs #
# #############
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
    };
    # Personal dotfiles repository for home-manager
    dotfiles = {
      url = "git+ssh://git@github.com/tokuchan/dotfiles.git";
      flake = false;
    };
  };
# [34] Inputs #

# ###########################
# [37] Outputs & Parameters #
# ###########################
  outputs= inputs@{ self, nixpkgs, home-manager, spacemacs, unstable, dotfiles, ... }:
  let
    system = "x86_64-linux";
    overlays = [
      (import ./overlays/default.nix)
    ];
    # allowUnfree = true to match this repo's blanket policy (docs/adr/0007)
    # -- packages.${system}.westinghouse-whtp203e-cups-driver below is
    # unfree, and without this `nix flake check` refuses to evaluate it
    # at all (a NixOS Host's own `pkgs` gets this via configuration.nix's
    # nixpkgs.config.allowUnfree, but this flake-level `pkgs` is a
    # separate instantiation used only for flake-level `packages` output
    # and didn't inherit it).
    pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
    unstablePkgs = import unstable {
      inherit system;
      config = {
        allowUnfree = true;
        allowUnfreePredicate = pkg: builtins.elem (pkgs.lib.getName pkg) [
          "vscode"
        ];
      };
    };

    # Fetch the AstroNvim template repository for Neovim config
    astroNvimSrc = pkgs.fetchgit {
      url    = "https://github.com/AstroNvim/template.git";
      rev    = "89ebfd35d6415634d82cc6f2991bf66c842872d0";
      sha256 = "0zy8s2aw24p4gxc71q3l1ik0prgy61rb6y670xq96chkdr4ds4wz";
    };

    # Hosts live at top-level ../hosts/<name>/nix/, one directory per
    # machine. Discover them instead of hardcoding a single host, so
    # adding a new host is just "create the directory". A host's Kind is
    # signaled purely by which files exist -- see CONTEXT.md ("Host
    # Kind") and docs/adr/0005: configuration.nix present -> NixOS Host
    # (nixosConfigurations); no configuration.nix but home.nix present ->
    # Home-Manager Host (homeConfigurations); neither -> a Flakes/
    # Legacy-Nix/Locked-down Host, which has no flake output at all.
    hostsDir = ../hosts;
    hostEntries = builtins.readDir hostsDir;
    isHostDir = name: type: type == "directory";
    hasConfigurationNix = name: builtins.pathExists (hostsDir + "/${name}/nix/configuration.nix");
    hasHomeNix = name: builtins.pathExists (hostsDir + "/${name}/nix/home.nix");

    nixosHostNames = builtins.attrNames (
      nixpkgs.lib.filterAttrs (name: type: isHostDir name type && hasConfigurationNix name) hostEntries
    );
    homeManagerHostNames = builtins.attrNames (
      nixpkgs.lib.filterAttrs
        (name: type: isHostDir name type && !hasConfigurationNix name && hasHomeNix name)
        hostEntries
    );

    extraSpecialArgs = {
      spacemacs = inputs.spacemacs;
      unstable = unstablePkgs;
      dotfiles = inputs.dotfiles;
      astroNvimTemplate = astroNvimSrc;
    };

    mkNixosHost = name: nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs; };
      modules = [
        ({ ... }: {
          nixpkgs.overlays = overlays;
        })

        (hostsDir + "/${name}/nix/configuration.nix")
        home-manager.nixosModules.home-manager
        {
          home-manager.extraSpecialArgs = extraSpecialArgs;
        }
      ];
    };

    mkHomeManagerHost = name: home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      inherit extraSpecialArgs;
      modules = [
        { nixpkgs.overlays = overlays; }
        (hostsDir + "/${name}/nix/home.nix")
      ];
    };
# [37] Outputs & Parameters #
  in {
    packages.${system}.westinghouse-whtp203e-cups-driver =
      pkgs.callPackage ./pkgs/westinghouse-whtp203e {
        driverUrl = "https://cdn.shopify.com/s/files/1/0609/7204/0349/files/Westinghouse_Linux_driver.deb";
        driverSha256 = "sha256-u6bCem/V+WQ4n5k6D05hRARkkWnWyIDI07VFJrXgmuY=";
      };

    nixosConfigurations = nixpkgs.lib.genAttrs nixosHostNames mkNixosHost;
    homeConfigurations = nixpkgs.lib.genAttrs homeManagerHostNames mkHomeManagerHost;
  };
}

