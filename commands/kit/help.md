# dotfiles kit

Toggle a Kit (kits/<name>/{nix,stow,container}) on the current host. Always updates hosts/<host>/nix/kits.nix and stow-links kits/<name>/stow. What else it does depends on this host's Kind (CONTEXT.md, "Host Kind"):

- NixOS Host / Home-Manager Host: rebuilds via `dotfiles host rebuild-switch`
- Flakes Host (nix + flakes, no home-manager): `nix profile install|remove nixpkgs#<name>`
- Legacy-Nix Host (nix, no flakes): `nix-env -iA|-e nixpkgs.<name>`
- Locked-down Host (no nix, podman/docker only): wires kits/<name>/container/ up as a run.sh command, if the Kit has one

- `install <name>`
- `remove <name>`
