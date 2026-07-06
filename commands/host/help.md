# dotfiles host

Manage this machine's NixOS configuration (`hosts/<hostname>/nix/`).

- `rebuild-switch` / `rebuild-boot` / `rebuild-test` / `dry-build` / `build`
- `check` -- `nix flake check`
- `update` -- update flake.lock inputs
- `gc` / `optimise` -- garbage-collect / optimise the nix store
- `fmt` -- nixfmt every *.nix file in the repo
- `edit <configuration|home|kits|hardware-configuration>` -- open that file for the current host
- `new <name>` -- scaffold hosts/<name>/{nix,stow} for a new machine
