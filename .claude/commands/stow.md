---
name: stow
description: Manage GNU Stow packages in the dotfiles repo — list, link, unlink, or scaffold a new package. Run after adding files to stow/ to apply them to $HOME.
user-invocable: true
allowed-tools:
  - Bash(ls *)
  - Bash(find *)
  - Bash(make link*)
  - Bash(stow *)
  - Bash(mkdir *)
  - Bash(git status *)
  - Bash(git diff *)
  - Skill
---

# /stow — Manage dotfile stow packages

Arguments: `$ARGUMENTS`

Dispatch on the first word of `$ARGUMENTS`:
- `list` (or no args) — show all packages and link status
- `link <package>` — stow a package into $HOME
- `unlink <package>` — remove a package's symlinks from $HOME
- `new <package>` — scaffold a new stow package directory

---

## Dispatch: no args or `list`

Show every directory under `stow/` and whether it is currently linked:

```sh
ls stow/
```

For each, check if its files appear as symlinks in `$HOME`:

```sh
find stow/<pkg> -type f | while read f; do
  target="$HOME/${f#stow/<pkg>/}"
  if [ -L "$target" ]; then echo "✓ $f → $target"
  else echo "✗ $f (not linked)"
  fi
done
```

---

## Dispatch: `link <package>`

```sh
make link-<package>
```

Report which symlinks were created. If stow reports a conflict (target already exists as a real file), show it clearly and ask the user how to resolve — do not force.

---

## Dispatch: `unlink <package>`

```sh
stow -d stow -t "$HOME" -D <package>
```

Report which symlinks were removed.

---

## Dispatch: `new <package>`

1. Ask the user what files this package will manage (e.g. `~/.config/foo/config.toml`).
2. Create the mirror directory structure under `stow/<package>/`:
   ```sh
   mkdir -p stow/<package>/<path-relative-to-HOME>
   ```
3. If the files already exist in `$HOME`, offer to move them into the stow package and re-link:
   ```sh
   mv ~/.config/foo/config.toml stow/<package>/.config/foo/config.toml
   make link-<package>
   ```
4. Invoke the `/commit` skill to track the new package.
