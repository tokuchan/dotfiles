# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository overview

This is a personal dotfiles repository for a NixOS system (`Asgard`, x86_64-linux). It has two parallel configuration systems:

- **`nixos/`** — flake-based NixOS + home-manager configuration
- **`stow/`** — GNU Stow packages that symlink dotfiles directly into `$HOME`

The `old-system/` directory contains legacy pre-NixOS configs and is not actively maintained.

## Common commands

All commands are run from the repo root. Run `make help` or `make -C nixos help` to see all targets.

### Dotfile symlinks (stow)
```sh
make link              # Stow all packages in stow/ into $HOME
make link-<package>    # Stow a single package (e.g. make link-fish)
```

### NixOS (Asgard)
```sh
make asgard-nix-rebuild-switch   # Build and activate (most common)
make asgard-nix-rebuild-test     # Activate without changing boot entry
make asgard-nix-dry-build        # Evaluate without building
make asgard-nix-check            # Run flake checks
make asgard-nix-update           # Update flake.lock
make asgard-nix-fmt              # Format all .nix files with nixfmt
make asgard-nix-gc               # Delete old generations and collect garbage
```

The `asgard-nix-*` targets delegate to `nixos/Makefile` with `FLAKE=path:$(NIXROOT)#Asgard`.

## Architecture

### NixOS flake (`nixos/`)
- **`flake.nix`** — inputs (nixpkgs 25.11, home-manager 25.11, spacemacs, nixos-unstable, dotfiles repo) and the single `nixosConfigurations.Asgard` output
- **`hosts/Asgard/configuration.nix`** — system-level config: boot, networking, KDE Plasma 6, NVIDIA drivers, services (PostgreSQL, Jellyfin, Tailscale, Podman), system packages
- **`hosts/Asgard/home.nix`** — home-manager config: user packages, program configs (git, neovim, tmux, zoxide, nushell, direnv, onedrive), dotfile sources, XDG config files (git/config, jj/config.toml)
- **`overlays/default.nix`** — custom nixpkgs overlays applied to both system and home
- **`pkgs/`** — custom derivations (`westinghouse-whtp203e` CUPS driver, `openport`)

Some packages are pulled from `unstable` (jujutsu, codex, vscode); this channel is threaded in as `extraSpecialArgs`.

Spacemacs config is split: `~/.emacs.d` → spacemacs framework (flake input), `~/.spacemacs.d` → personal config from the `spacemacs/` folder in this dotfiles repo (also a flake input).

AstroNvim is fetched at a pinned rev in `flake.nix` and merged with `dotfiles/nvim/` into `~/.config/nvim`.

### Stow packages (`stow/`)
Each subdirectory is a stow package mirroring the `$HOME` layout. Active packages: `bash`, `fish`, `fonts`, `gdb`, `git`, `git-config`, `jujutsu`, `kitty`, `lazygit`, `logger`, `spacemacs`, `ssh`, `tmux`.

### Internal documentation convention
Nix and Makefile sections use bracketed numbers (e.g. `[34]`) as TOC anchors. Search with `grep -n '\[NN\]'` to jump to a section.

## Key details
- Target host: `Asgard` (only one host is configured)
- NixOS channel: `nixos-25.11`; unstable packages use `nixos-unstable`
- `home-manager` is embedded as a NixOS module (`useGlobalPkgs = true`, `useUserPackages = true`)
- `programs.home-manager.enable = true` must remain the last line in `home.nix`
- Git commits are GPG-signed by default (SSH key format)
- `sudo` password is disabled for the `wheel` group on this machine
