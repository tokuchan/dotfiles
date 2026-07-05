# claude

Personal Claude Code configuration: global `CLAUDE.md`, slash commands
(`.claude/commands/`), and personally-authored skills (`.claude/skills/` —
see the README there for why this isn't the mattpocock/skills clone).

Install with `make link-claude`.

## Depends on `stow/scripts`

Some commands here shell out to executables that live in the `scripts`
package, not this one — notably `/commit` and `/push`, which call
`repo-info`, `do-commit`, `git-do-commit`, `jj-do-commit`,
`fossil-do-commit`, and `flake8-diff`. Installing `claude` without also
installing `scripts` leaves those commands broken on a fresh machine.

Run both:

```sh
make link-claude
make link-scripts
```

or just `make link` to install every package at once.
