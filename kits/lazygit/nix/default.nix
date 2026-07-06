{ config, lib, ... }:
{
  options.kits.lazygit.enable = lib.mkEnableOption "the lazygit kit";

  config = lib.mkIf config.kits.lazygit.enable {
    programs.lazygit.enable = true;
  };
}
