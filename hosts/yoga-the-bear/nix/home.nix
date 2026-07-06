{ config, pkgs, lib, unstable, ... }:
let
  kitsDefaults = (import ../../../kits/default-kits.nix).defaultKits;
  kitsHostState = import ./kits.nix;
  kitsEffective = lib.subtractLists kitsHostState.excludedKits (kitsDefaults ++ kitsHostState.enabledKits);
in
{
  imports = [ ../../../kits ];

  kits = lib.genAttrs kitsEffective (name: { enable = true; });

  home.username = "seans";
  home.homeDirectory = "/home/seans";
  home.stateVersion = "25.05";

  xdg.enable = true;
}
