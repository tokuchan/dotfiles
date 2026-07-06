{ config, lib, pkgs, ... }:

let
  kitsRoot = ./.;

  hasNixModule = name: builtins.pathExists (kitsRoot + "/${name}/nix/default.nix");

  kitDirNames = builtins.attrNames (
    lib.filterAttrs (name: type: type == "directory") (builtins.readDir kitsRoot)
  );

  # Kits with their own kits/<name>/nix/default.nix -- custom packaging
  # (a flake input, a non-nixpkgs derivation, multiple options, etc). Each
  # declares its own `kits.<name>.enable` option and real config.
  customKitDirs = builtins.filter hasNixModule kitDirNames;

  # Kits that only have a kits/<name>/stow/ (no nix/ at all) -- pure
  # dotfiles with nothing for Nix to toggle. They still need a
  # `kits.<name>.enable` option to exist so the Default Kits List / Kit
  # State File can turn them on without erroring; it's a no-op on the Nix
  # side and exists purely so `dotfiles kit` has something to check when
  # deciding whether to stow-link.
  stowOnlyKitDirs = builtins.filter (name: !hasNixModule name) kitDirNames;

  # Kits that are just "install this one nixpkgs package" -- no directory
  # at all, just a name in simple-kits.nix.
  simpleKitNames = (import (kitsRoot + "/simple-kits.nix")).names;
in {
  imports = map (name: kitsRoot + "/${name}/nix") customKitDirs;

  options.kits = lib.genAttrs (simpleKitNames ++ stowOnlyKitDirs) (name: {
    enable = lib.mkEnableOption "the ${name} kit";
  });

  config.home.packages = lib.concatMap
    (name: lib.optional config.kits.${name}.enable pkgs.${name})
    simpleKitNames;
}
