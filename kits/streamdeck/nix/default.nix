{ config, lib, pkgs, unstable, ... }:

{
  options.kits.streamdeck.enable = lib.mkEnableOption "the streamdeck kit";

  config = lib.mkIf config.kits.streamdeck.enable {
    # nixos-25.11 (stable) is stuck on streamcontroller 1.5.0-beta.8, whose
    # pinned plugin-store branch has a dead plugin manifest entry that
    # crashes the store view entirely (unhandled `manifest.get(...)` on
    # None in PluginPage.py). nixos-unstable already carries beta.14,
    # pointed at a materially newer store branch -- same pattern as the
    # jujitsu Kit's use of `unstable`.
    home.packages = [
      unstable.streamcontroller
      pkgs.playerctl
    ];
  };
}
