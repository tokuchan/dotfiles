## Tool-first workflow

Before proposing or running any multi-step shell sequence, check the `tooling-review`
snapshot for an existing tool. Prefer invoking a script or skill over raw shell commands —
it costs fewer tokens, keeps workflows repeatable, and surfaces existing tools to the user.

Run `tooling-review` at the start of sessions where tooling work is expected.

## Personal skill authoring

When writing a new Claude Code skill for personal use (via `/write-a-skill` or
otherwise), save it to `~/dotfiles/kits/claude/stow/dot-claude/skills/<skill-name>/`
(as `<skill-name>/SKILL.md` plus any bundled resources), not to `~/Projects/skills`
(the mattpocock/skills clone). That clone tracks a third-party upstream repo;
anything meant to be mine and to travel to other machines belongs in the dotfiles
kit instead.

There is no `make link-claude` target — this repo has no Makefile; it's driven by
its own `./dotfiles` command wrapper (a renamed `run.sh`, same pattern as other
personal projects). To link a newly-added skill into `~/.claude/skills/`:

- If the host's own `stow` is >= 2.4.1 (`stow --version`; check before relying on
  this — older `--dotfiles`-mode stow has a real bug merging into an
  already-populated target dir, e.g. `~/.claude` with live session data in it):
  `stow -d ~/dotfiles/kits/claude -t "$HOME" --dotfiles stow` directly, no
  container needed.
- Otherwise, `~/dotfiles/dotfiles --mirror "$HOME" stow -d kits/claude -t "$HOME"
  --dotfiles stow` runs the same thing inside `run.sh`'s pinned container.
- Avoid `~/dotfiles/dotfiles kit install claude` just to pick up a new skill file —
  it also edits `kits.nix` and can trigger a full `host rebuild-switch` on a
  NixOS/home-manager host, which is a much bigger action than linking one file.
