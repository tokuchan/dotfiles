# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository overview

This is a personal dotfiles repository supporting five **Host Kinds** (NixOS Host → Home-Manager Host → Flakes Host → Legacy-Nix Host → Locked-down Host — see `CONTEXT.md`, "Host Kind"), not just NixOS. Currently one real host, `Asgard` (NixOS, x86_64-linux), with more planned across other Linux distros, macOS, and possibly BSDs. See `CONTEXT.md` for the full glossary and `docs/adr/` for the design decisions behind this layout. Four top-level trees:

- **`nix/`** — shared Nix plumbing: `flake.nix`, `flake.lock`, `overlays/`, `pkgs/`. Not host- or Kit-specific.
- **`hosts/<host>/`** — per-host, not shared: `nix/` (`configuration.nix`, `home.nix`, `hardware-configuration.nix`, `kits.nix`) and `stow/` (dotfiles specific to that one machine).
- **`kits/<name>/`** — a **Kit**: the single unit for "a tool I use," combining its Nix packaging (`nix/`) and its dotfiles (`stow/`) in one directory. Every host opts into a shared Default Kits List (`kits/default-kits.nix`) plus its own per-host additions/exclusions (`hosts/<host>/nix/kits.nix`).
- **`docs/adr/`** — architecture decision records for this layout.

The `old-system/` directory contains legacy pre-NixOS configs and is not actively maintained.

## Common commands

All commands run through `./dotfiles` (a symlink to `.run/run.sh`, vendored as a git submodule at `.run/` from `tokuchan/run.sh`) from the repo root. Run `./dotfiles --list-commands` or `./dotfiles --help` to see everything.

### Host
```sh
dotfiles host name             # Resolve this machine's identity (override -> WSL -> hostname)
dotfiles host rebuild-switch   # nixos-rebuild switch (NixOS) or home-manager switch (Home-Manager) -- errors clearly on the bottom three Host Kinds
dotfiles host rebuild-test     # Activate without changing boot entry (NixOS); home-manager switch (Home-Manager)
dotfiles host dry-build        # Evaluate/build without activating
dotfiles host check            # Run flake checks
dotfiles host update           # Update flake.lock
dotfiles host fmt              # Format all .nix files with nixfmt
dotfiles host gc               # Delete old generations and collect garbage
dotfiles host edit configuration   # $EDITOR hosts/<host>/nix/configuration.nix
dotfiles host new [name] [--home-manager|--minimal]   # Probe this machine, scaffold hosts/<name>/{nix,stow}; name defaults to `dotfiles host name`
```

All `host`/`kit` commands resolve the current machine's name via `dotfiles host name` (never inline `hostname`), and evaluate the flake as `git+file://<repo>?dir=nix#<host>` — plain `path:` flake refs can't reach sibling `hosts/`/`kits/` trees, only the git-aware form can. Which of `nixosConfigurations`/`homeConfigurations`/neither a host produces depends on which files exist in `hosts/<host>/nix/` (file presence, since flake eval is pure and can't probe the live machine) — see `CONTEXT.md`, "Host Kind".

### Kits
```sh
dotfiles kit install <name>    # Enable a Kit on this host -- mechanism depends on Host Kind
dotfiles kit remove <name>     # Reverse of install
dotfiles kit list              # Every available Kit + installation status, tab-separated
```

On a NixOS/Home-Manager Host this edits `kits.nix` and rebuilds. On a Flakes Host (Nix + flakes, no home-manager) it's `nix profile install|remove nixpkgs#<name>` — note `nix profile remove` matches by flake attribute path (`legacyPackages.x86_64-linux.<name>`), not by bare name, and exits 0 even on a no-match. On a Legacy-Nix Host (Nix, no flakes) it's `nix-env -iA|-e nixpkgs.<name>`. On a Locked-down Host (no Nix, `podman`/`docker` only) it wires `kits/<name>/container/` up as a `run.sh` command, if the Kit has one. Only a `kits/simple-kits.nix` entry or a Kit with an explicit `kits/<name>/nixpkgs-attribute` opt-in is ever attempted via nix profile/nix-env — a directory-based Kit without one just gets its dotfiles stowed, with a note (see docs/adr/0009). Kit Stow (`stow/`) applies in every case, via `dotfiles stow` (Containerized Stow — see CONTEXT.md) unless the host's own `stow` is already `>= 2.4.1`, in which case `kit install|remove` call it directly and skip the container (Host Stow Fast Path — see CONTEXT.md and docs/adr/0012).

`dotfiles host check` runs `nix flake check`, then a stale-symlink/blocked-target sweep across every Kit's stow tree (catches leftovers from a prior restructuring pointing at a now-dead path, or a real file blocking a future stow), then an activation-drift check: for each installed Kit with a Kit Command (`kits/<name>/command`, or the Kit name itself for a `simple-kits.nix` entry), verifies the command is actually on `PATH` — catches a Kit that was declared installed but never activated with `rebuild-switch`.

### Repo shortcuts
```sh
dotfiles status   # git status --short
dotfiles pull     # git pull --ff-only
dotfiles test     # bats tests/ -- run before committing any change to commands/, nix/, hosts/, or kits/ (docs/adr/0011)
```

## Architecture

### Shared Nix plumbing (`nix/`)
- **`flake.nix`** — inputs (nixpkgs 25.11, home-manager 25.11, spacemacs, nixos-unstable, dotfiles repo) and two outputs generated by scanning `hosts/*/nix/` (`builtins.readDir`): `nixosConfigurations` for hosts with `configuration.nix`, `homeConfigurations` (via `home-manager.lib.homeManagerConfiguration`) for hosts with only `home.nix`. Adding a host is "create the directory," no flake.nix edit needed. Hosts with neither file (Flakes/Legacy-Nix/Locked-down) produce no flake output at all.
- **`overlays/default.nix`** — custom nixpkgs overlays applied to both system and home
- **`pkgs/`** — custom derivations not tied to one Kit or host (`westinghouse-whtp203e` CUPS driver, `openport`, `pinentry-auto`)

Some packages are pulled from `unstable` (jujutsu, codex, vscode); this channel is threaded in as `extraSpecialArgs`.

### Hosts (`hosts/<host>/`)
- **`nix/configuration.nix`** — system-level config: boot, networking, KDE Plasma 6, NVIDIA drivers, services, system packages
- **`nix/home.nix`** — home-manager config: computes the effective Kit set (`Default Kits List ++ enabledKits - excludedKits`) and imports `kits/`; anything not yet extracted into a Kit still lives here directly (raw `home.packages`, `programs.*` blocks not covered by a Kit)
- **`nix/kits.nix`** — the Kit State File for this host (`enabledKits`/`excludedKits`); the only file `dotfiles kit install|remove` writes to
- **`stow/`** — Host Stow: dotfiles specific to this machine, not shared, not Kit-shaped

### Kits (`kits/<name>/`)
- **`nix/default.nix`** — declares `kits.<name>.enable` and, when present, real config (a package, a `programs.*` block, a custom derivation via a flake input). Only usable on a NixOS or Home-Manager Host. Kits with no `nix/` at all get a no-op enable option auto-generated by `kits/default.nix`, purely so the Default Kits List can gate their `stow/` linking.
- **`stow/`** — Kit Stow: that tool's dotfiles, stowed with GNU Stow's `--dotfiles` flag (`dot-config/` on disk → `.config/` when linked). Applies regardless of Host Kind.
- **`container/`** — Kit Container (`pkg` + `main.sh`): for a Locked-down Host, wired up as a `run.sh` command instead of home-manager. Not yet built for any Kit — infrastructure only (`dotfiles kit install` looks for it and errors clearly if absent).
- **`command`** — Kit Command (optional): the real command this Kit provides, when it differs from the Kit's own name (`jujitsu` → `jj`, `lastpass-cli` → `lpass`, `git-repo` → `repo`) or to opt a directory-based Kit into the activation-drift check at all (most aren't checked — config-only or many-commands Kits like `claude`/`fonts`/`scripts` have no single command to check). Currently set for `diffr`, `git`, `git-repo`, `jujitsu`, `kitty`, `lastpass-cli`, `lazygit`, `tmux`.
- **`kits/default.nix`** — auto-imports every `kits/*/nix/default.nix`; also turns plain nixpkgs-package names in `kits/simple-kits.nix` into trivial enable options with no per-Kit directory needed
- **`kits/default-kits.nix`** — the Default Kits List: Kit names enabled on every host unless overridden

Notable Kits: `spacemacs` (`~/.emacs.d` from the `spacemacs` flake input, `~/.spacemacs.d` from the self-referential `dotfiles` flake input, `~/.spacemacs` from this Kit's stow — see the Kit's `nix/default.nix` for a caveat about the `${dotfiles}/spacemacs` path being empty upstream); `astro-nvim` (AstroNvim template + `${dotfiles}/nvim` merge, same caveat).

### Internal documentation convention
Nix files use bracketed numbers (e.g. `[34]`) as TOC anchors. Search with `grep -n '\[NN\]'` to jump to a section.

## Key details
- Target host: `Asgard` (NixOS); more hosts of any Host Kind are planned (`dotfiles host new` to scaffold one, probing the live machine rather than assuming NixOS)
- NixOS channel: `nixos-25.11`; unstable packages use `nixos-unstable`
- `home-manager` is embedded as a NixOS module on Asgard (`useGlobalPkgs = true`, `useUserPackages = true`); a Home-Manager Host uses standalone `home-manager.lib.homeManagerConfiguration` instead
- `programs.home-manager.enable = true` must remain the last line in `home.nix`
- Git commits are GPG-signed by default (SSH key format)
- `sudo` password is disabled for the `wheel` group on this machine
- `system` is hardcoded to `x86_64-linux` throughout `nix/flake.nix` — real cross-architecture (aarch64-darwin, etc.) support is a separate, later concern
- Deferred: a handful of Kits from the pre-restructuring `.gitmodules` list still need real custom derivations rather than a nixpkgs package (`toolchest`, `pass-fzf`, `nu_plugin_bash_env`, `asc-key-to-qr-code-gif`, `dracula-gitk`, `gdb-dashboard`) — not yet built.
- `run.sh`'s own container side (`Dockerfile`, top-level `flake.nix`/`flake.lock`) is bootstrapped and used by `dotfiles stow`, but no Kit has a `container/` yet — Kit Container itself is still infrastructure-only.
- Deferred: `commands/host/check`'s progress bar currently redraws in place via bare `\r`/`\033[K` (see its own comments). A nicer future version would be a standalone helper program (not part of the plain-sh command scripts) that pins a status/progress region at the bottom of the terminal via DECSTBM scroll-region escapes, with two separate regions — one fed by the wrapped command's stdout, one by its stderr — so warnings scroll in the upper region while the bar stays fixed at the bottom (the classic npm/cargo/docker-build style UI). Needs: real terminal-size tracking (not just once at startup — SIGWINCH), a reliable way to route stdout to one region and stderr to the other (exact plumbing not yet worked out), and — critically — a trap that restores the full scroll region on any exit path (including a crash), so a bug in the helper can never leave the user's shell in a broken state. Not started.
