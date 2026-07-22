{ config, lib, pkgs, ... }:
{
  options.kits.diffr.enable = lib.mkEnableOption "the diffr kit";

  # No home-manager `programs.diffr` module exists -- diffr is a plain
  # CLI tool, not a configurable program, so this just installs the
  # package. Its actual invocation is stow/dot-local/bin/diffr.sh (a
  # thin wrapper pinning color options), which the lazygit Kit's own
  # config.yml already wires up as its diff pager -- lazygit hard-
  # depends on this Kit for that to work, not just as a nice-to-have.
  config = lib.mkIf config.kits.diffr.enable {
    home.packages = [ pkgs.diffr ];
  };
}
