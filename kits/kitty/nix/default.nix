{ config, lib, pkgs, ... }:
{
  options.kits.kitty.enable = lib.mkEnableOption "the kitty kit";

  config = lib.mkIf config.kits.kitty.enable {
    home.packages = [ pkgs.kitty ];
  };
}
