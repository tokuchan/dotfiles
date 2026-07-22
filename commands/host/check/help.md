Run `nix flake check`, then verify installed Kits with a known command are actually on PATH.

Catches config changes that were declared (e.g. via `dotfiles kit install`) but not yet activated with `dotfiles host rebuild-switch` -- `nix flake check` only evaluates/builds, it has no visibility into live activation state.

Shows a progress bar across its three phases (nix flake check, the stale-symlink sweep, the activation-drift check) by default when stderr is a terminal. Pass `--no-progress-bar` for clean, unadorned output when driving this from a script or log file, or `--progress-bar` to force it on regardless of tty detection.
