{ config, lib, ... }:
{
  options.kits.git.enable = lib.mkEnableOption "the git kit";

  config = lib.mkIf config.kits.git.enable {
    programs.git = {
      enable = true;

      # GPG
      signing = {
        key = "2CFB34472C0A32DCE9A68331BF5AD387E51A0441";
        signByDefault = true;
      };

      settings = {
        user.name = "Sean Spillane";
        user.email = "sean@spillane.us";
        gpg.format = "openpgp";
        gpg.program = "gpg";
      };
    };
  };
}
