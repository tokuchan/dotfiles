{ config, lib, pkgs, ... }:
{
  options.kits.keychain.enable = lib.mkEnableOption "the keychain kit";

  config = lib.mkIf config.kits.keychain.enable {
    home.packages = [ pkgs.keychain ];
  };
}
