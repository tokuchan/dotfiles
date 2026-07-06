# scripts

General-purpose `.local/bin` executables: VCS helpers (`repo-info`,
`do-commit`, `git-do-commit`, `jj-do-commit`, `fossil-do-commit`,
`flake8-diff`), plus `approval-cycle`, `tooling-review`, `nix-run`.

Install with `dotfiles kit install scripts`.

## Depended on by the `claude` Kit

The `/commit` and `/push` slash commands in the `claude` Kit call
several of these executables directly (`repo-info`, `do-commit` and its
VCS-specific variants, `flake8-diff`). If you install `claude` without
also installing this Kit, those commands will fail on a fresh machine —
install both. Both are in the Default Kits List, so this only matters
if one was excluded for a host.
