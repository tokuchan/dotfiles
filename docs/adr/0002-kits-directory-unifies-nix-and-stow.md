# Kits unify Nix modules and stow config under one directory per tool

Each Kit lives at `kits/<name>/`, containing a `nix/` subdirectory (the Nix module) and a `stow/` subdirectory (the tool's dotfiles). This replaces the previous split where a tool's Nix packaging and its dotfiles config would live in unrelated top-level trees (`nixos/` vs `stow/`). `dotfiles kit install <name>` stows from `kits/<name>/stow` with GNU Stow's `--dotfiles` flag, so repo file names stay visible (`dot-config/` on disk, symlinked to `.config`) instead of the tree being full of literally-hidden files.

We considered keeping Nix modules under `nixos/kits/<name>/` and stow packages under `stow/<name>/`, cross-referenced only by matching directory names. We rejected this because it preserves the exact "two worlds" split this whole redesign was meant to resolve — a reader would still have to check two unrelated trees to understand one tool. The `nix/` vs `stow/` split *within* a Kit directory exists so GNU Stow (run with `-d kits/<name>`, package `stow`) never tries to link the Nix module files into `$HOME`.

Tool-shaped things move into `kits/`, including former "always-on baseline" dotfiles like fish, git, and ssh config (see ADR 0004 — there is no top-level `stow/` anymore). Only things that are genuinely host-specific and not reusable stay in `hosts/<host>/` (see ADR 0003 for that split).
