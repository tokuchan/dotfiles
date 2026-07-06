## Tool-first workflow

Before proposing or running any multi-step shell sequence, check the `tooling-review`
snapshot for an existing tool. Prefer invoking a script or skill over raw shell commands —
it costs fewer tokens, keeps workflows repeatable, and surfaces existing tools to the user.

Run `tooling-review` at the start of sessions where tooling work is expected.

## Personal skill authoring

When writing a new Claude Code skill for personal use (via `/write-a-skill` or
otherwise), save it to `~/dotfiles/stow/claude/.claude/skills/<skill-name>/`, not to
`~/Projects/skills` (the mattpocock/skills clone). That clone tracks a third-party
upstream repo; anything meant to be mine and to travel to other machines belongs in
the dotfiles stow package instead. After adding a skill there, run `make link-claude`
so it's symlinked into `~/.claude/skills/`.
