# Dotfiles Repo

Personal dotfiles and NixOS host configuration repo (host `Asgard`, with more hosts planned). Three top-level trees: `nix/` (shared plumbing), `hosts/<host>/` (per-host, not shared), and `kits/<name>/` (shared, tool-scoped). There is no top-level `stow/` — every tool, including what used to be "always-on baseline dotfiles," is a Kit; which Kits apply everywhere is controlled by a Default Kits list rather than a separate mechanism.

## Language

**Kit**:
A named, reusable bundle for one tool's Nix packaging and/or dotfiles, installable per-host via `dotfiles kit install|remove <name>` (which edits that host's Kit State File). Lives at `kits/<name>/`, split into a `nix/` subdirectory (the Nix module: enable option, package or custom derivation) and a `stow/` subdirectory (that tool's dotfiles — see Kit Stow). Whether a Kit is present on a given host is controlled by that host's Kit State File plus the Default Kits list.
_Avoid_: "package" alone (ambiguous with Nix Package); "stow package" (the old, now-eliminated top-level concept)

**Default Kits List**:
A shared (not per-host) list of Kit names enabled on every Host by default. A Host's Kit State File can override this per Kit — `enabledKits` adds Kits not in the default list, `excludedKits` turns off a default Kit for that Host only. Replaces the old top-level `stow/` tree's job of "linked everywhere regardless" — former baseline packages (fish, bash, git, ssh, kitty, claude, etc.) become ordinary Kits that simply appear in this list.

**Nix Package**:
A nixpkgs derivation (or custom derivation under `nix/pkgs/`) declared in a host's `configuration.nix`/`home.nix`, directly or via a Kit module.
_Avoid_: "package" alone when Kit is meant

**Task Runner**:
`dotfiles` — a symlink at the repo root to `.run/run.sh` (vendored from `tokuchan/run.sh` as a git submodule at `.run/`). Replaces the Makefile as the single entry point for all repository automation: `dotfiles kit ...`, `dotfiles host ...`, nix rebuilds, stow linking. Commands live in a `commands/` directory tree at the repo root; some dispatch into containers, some dispatch directly on the host.
_Avoid_: "Makefile" (being retired), "run.sh" (that's the vendored engine; the invoked name is `dotfiles`)

**Host**:
One machine this repo configures (currently only `Asgard`, more planned). Its files live under `hosts/<host>/`. Managed via `dotfiles host ...` commands, which resolve the current machine's hostname by default to pick which `hosts/<host>/` to act on (e.g. `dotfiles host edit configuration` opens `hosts/Asgard/nix/configuration.nix` when run on Asgard). `dotfiles host new <name>` scaffolds a fresh `hosts/<name>/{nix,stow}` for a new machine.

**Host Configuration**:
The Nix files for one Host: `hosts/<host>/nix/configuration.nix` (system-level), `hosts/<host>/nix/home.nix` (home-manager level), `hosts/<host>/nix/hardware-configuration.nix`.

**Kit State File**:
`hosts/<host>/nix/kits.nix` — a small, machine-managed file listing `enabledKits` (additions to the Default Kits List) and `excludedKits` (removals from it) for that host. Effective Kits for a host = `(Default Kits List ++ enabledKits) - excludedKits`. The only file `dotfiles kit install|remove` writes to; it never edits the hand-authored `home.nix`/`configuration.nix` directly.

**Kit Stow**:
The `stow/` subdirectory inside a Kit (`kits/<name>/stow/`) — dotfiles for that tool, linked only when the Kit is installed on a host (by Kit State File or Default Kits List). Uses GNU Stow's `--dotfiles` translation (`dot-config/` on disk → `.config/` when linked) so the repo tree stays visible rather than full of literally-hidden files.

**Host Stow**:
`hosts/<host>/stow/` — dotfiles specific to one Host that don't belong in any Kit and aren't shared with other hosts. The only stow-managed tree left that isn't a Kit.

**Shared Nix Plumbing**:
Top-level `nix/` — `flake.nix`, `flake.lock`, `overlays/`, `pkgs/` (custom derivations not tied to one Kit or Host, e.g. `westinghouse-whtp203e`, `openport`). Renamed from `nixos/` because that name implied it was the whole NixOS tree; now Hosts and Kits each carry their own nix code too.
_Avoid_: "nixos/" (old name, being retired)
