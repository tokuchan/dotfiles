final: prev: {
  openport = final.callPackage ../pkgs/openport/default.nix { };
  pinentry-auto = final.callPackage ../pkgs/pinentry-auto/default.nix { };
}
