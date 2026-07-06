{
  # Kits that are just "install this one nixpkgs package" -- no dedicated
  # kits/<name>/ directory needed. kits/default.nix turns each name here
  # into a `kits.<name>.enable` option plus a home.packages entry.
  # See docs/adr/0002 and docs/adr/0004.
  #
  # These 12 are opt-in only (not in kits/default-kits.nix) -- recovered
  # from 28 dead .gitmodules entries that had no gitlink and no path on
  # disk. Confirmed unused (no reference anywhere in host configs) and
  # confirmed their nixpkgs attribute name still resolves.
  names = [
    "autojump"
    "diff-pdf"
    "entr"
    "fzf"
    "git-annex"
    "git-repo"
    "lastpass-cli"
    "lnav"
    "neofetch"
    "pyenv"
    "rclone"
    "reptyr"
  ];
}
