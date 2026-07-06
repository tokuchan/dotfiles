# dotfiles host

Manage this machine's NixOS/home-manager configuration (`hosts/<host>/nix/`). See CONTEXT.md ("Host Kind") for the five tiers this branches on.

- `name` -- print the current host's resolved identity (override file/env, WSL distro, else `hostname`)
- `rebuild-switch` / `rebuild-boot` / `rebuild-test` / `dry-build` / `build` -- `nixos-rebuild`/`home-manager switch` depending on Host Kind; errors clearly if this host has neither `configuration.nix` nor `home.nix`
- `check` -- `nix flake check`
- `update` -- update flake.lock inputs
- `gc` / `optimise` -- garbage-collect / optimise the nix store
- `fmt` -- nixfmt every *.nix file in the repo
- `edit <configuration|home|kits|hardware-configuration>` -- open that file for the current host
- `new [name]` -- probe this machine and scaffold hosts/<name>/{nix,stow}; name defaults to `dotfiles host name`
