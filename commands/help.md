# dotfiles

Task runner for this dotfiles repo: NixOS host configs (`nix/`, `hosts/`)
and Kits (`kits/`) -- see CONTEXT.md and docs/adr/ for the concepts.

- `dotfiles host ...`   -- build/rebuild/edit a host's NixOS configuration
- `dotfiles kit install|remove <name>` -- toggle a Kit on this host
- `dotfiles status` / `dotfiles pull`  -- repo git shortcuts
