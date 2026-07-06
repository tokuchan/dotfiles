Toggle a Kit on this host, using whichever mechanism this host's Kind supports.

Always updates `hosts/<host>/nix/kits.nix` and stow-links/unlinks `kits/<name>/stow`. On a NixOS or Home-Manager Host that also triggers a rebuild; on a Flakes/Legacy-Nix/Locked-down Host it dispatches to `nix profile`, `nix-env`, or a Kit Container command instead.
