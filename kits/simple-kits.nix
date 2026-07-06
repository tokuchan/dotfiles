{
  # Kits that are just "install this one nixpkgs package" -- no dedicated
  # kits/<name>/ directory needed. kits/default.nix turns each name here
  # into a `kits.<name>.enable` option plus a home.packages entry.
  # See docs/adr/0002 and docs/adr/0004.
  names = [ ];
}
