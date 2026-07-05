# scripts

General-purpose `.local/bin` executables: VCS helpers (`repo-info`,
`do-commit`, `git-do-commit`, `jj-do-commit`, `fossil-do-commit`,
`flake8-diff`), plus `approval-cycle`, `tooling-review`, `nix-run`.

Install with `make link-scripts`.

## Depended on by `stow/claude`

The `/commit` and `/push` slash commands in the `claude` package call
several of these executables directly (`repo-info`, `do-commit` and its
VCS-specific variants, `flake8-diff`). If you install `claude` without
also installing this package, those commands will fail on a fresh
machine — install both, or just run `make link` to install everything.
