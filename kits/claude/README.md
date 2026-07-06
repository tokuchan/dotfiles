# claude

Personal Claude Code configuration: global `CLAUDE.md`, slash commands
(`.claude/commands/`), and personally-authored skills (`.claude/skills/` —
see the README there for why this isn't the mattpocock/skills clone).

Install with `dotfiles kit install claude`.

## Depends on the `scripts` Kit

Some commands here shell out to executables that live in the `scripts`
Kit, not this one — notably `/commit` and `/push`, which call
`repo-info`, `do-commit`, `git-do-commit`, `jj-do-commit`,
`fossil-do-commit`, and `flake8-diff`. Installing `claude` without also
installing `scripts` leaves those commands broken on a fresh machine.

Both `claude` and `scripts` are in the Default Kits List, so this is
only a concern if you've excluded one of them for a host. Otherwise
install both explicitly:

```sh
dotfiles kit install claude
dotfiles kit install scripts
```
