Run `nix flake check`, then verify installed Kits with a known command are actually on PATH.

Catches config changes that were declared (e.g. via `dotfiles kit install`) but not yet activated with `dotfiles host rebuild-switch` -- `nix flake check` only evaluates/builds, it has no visibility into live activation state.
