---
name: commit
description: Commit staged/pending changes using the correct VCS (Fossil, jj, or git). Writes a Conventional Commits message with a Keep a Changelog body.
user-invocable: true
allowed-tools:
  - Bash(repo-info)
  - Bash(git diff *)
  - Bash(git status *)
  - Bash(git log *)
  - Bash(git add *)
  - Bash(jj diff *)
  - Bash(jj status *)
  - Bash(jj log *)
  - Bash(jj split *)
  - Bash(jj describe *)
  - Bash(fossil diff *)
  - Bash(fossil status *)
  - Bash(fossil timeline *)
  - Bash(fossil extras *)
  - Bash(fossil add *)
  - Bash(do-commit)
  - Bash(git-do-commit)
  - Bash(jj-do-commit)
  - Bash(fossil-do-commit)
  - Bash(make *)
  - Bash(flake8-diff)
  - Bash(grep *)
  - Bash(cat CLAUDE.md)
  - Bash(cat Makefile)
  - Skill
---

# /commit — Commit changes with Conventional Commits + Keep a Changelog body

Arguments: `$ARGUMENTS`

Optional argument: a short hint about what changed (used to seed the commit type/scope).

---

## Step 1 — Detect the VCS

Run:

```sh
repo-info
```

Output is `<vcs-type> <root-path>`. If it fails (exit 1), tell the user and stop.

---

## Step 1.5 — Run the project gate

Before inspecting changes, check whether the project defines a gate command:

1. Look for a `gate` target in `Makefile` (run `cat Makefile` or `cat CLAUDE.md` if already in context).
2. If a `gate` target (or equivalent quality gate) exists, run it now:

```sh
make gate
```

**If the gate fails:** run `flake8-diff` to check whether the failures are in files you changed:

```sh
flake8-diff
```

- If `flake8-diff` **exits 0** (no violations in changed files): all failures are pre-existing in untouched files. Show the pre-existing list, explain this, and ask the user whether to proceed or fix first.
- If `flake8-diff` **exits 1** (violations in your changed files): new errors introduced by the current changes. Report them and stop — do not commit until fixed.
- If `flake8-diff` **exits 2** (VCS or flake8 unavailable): report the full gate failure and stop.

**If no gate target exists:** check `CLAUDE.md` for any documented pre-commit instructions (e.g. `make test`, a lint script, a type-check step). Run whatever is specified. If nothing is documented, skip this step.

**If the gate passes (or was skipped):** continue to Step 2.

---

## Step 2 — Inspect pending changes

### git
```sh
git status --short
git diff --stat HEAD
git log --oneline -5
```

If nothing is staged and there are unstaged changes, ask the user which files to stage — do NOT silently run `git add -A`. Show the list of changed files and let the user decide. Only proceed once files are staged.

If nothing is staged and no unstaged changes exist either, tell the user there is nothing to commit.

### jj
```sh
jj status
jj diff --stat
jj log -r @ --no-graph -T 'description'
```

jj has no staging area — all tracked changes in the working copy commit (`@`) are included.

After reviewing `jj diff --stat`, assess whether the changeset spans **multiple logical features** (e.g., a new command plus its tests plus an unrelated refactor). If it does, proceed to Step 2.5 before drafting messages. If it's a single cohesive change, skip to Step 3.

### fossil
```sh
fossil status
fossil extras
fossil diff --brief
fossil timeline -n 5
```

Fossil has no staging area — all tracked changes are included. `fossil extras` lists untracked files. If any extras exist that should be committed, ask the user whether to add them:

```sh
fossil add <file>
```

Do NOT run `fossil add .` without explicit user approval.

### fish_variables guard (all VCS)

If the pending changes touch a file named `fish_variables` (fish's universal-variable
dump), check its diff for `SETUVAR` lines on any of these session-scoped variables that
should never be committed as universal (`-U`) — they're meant to be set per-shell with
`set -x`, not persisted machine-wide:

- `PINENTRY_USER_DATA` (forces pinentry mode; see nixos/pkgs/pinentry-auto) — add more
  here as they come up.

If a blocklisted line appears, stop and tell the user which variable and value, and ask
whether to exclude it from the commit (and unset it with `set -Ue <name>`) before proceeding.

---

## Step 2.5 — Split jj working copy into atomic commits (jj only)

Skip this step if the VCS is not jj, or if the changeset is a single cohesive feature.

### Detect and propose

If the diff spans multiple logical features, propose a split plan to the user:

```
Proposed atomic commits:
  A — feat(signatures): add 2-up imposition command
      files: src/pdf/signatures.py, src/pdf/commands/signatures.py, tests/test_signatures.py

  B — feat(blank): add blank page renderer with typst
      files: src/pdf/blank.py, src/pdf/commands/blank.py, tests/test_blank.py

  (remaining) — chore: register new commands in cli
      files: src/pdf/cli.py
```

Show the plan and ask for approval or edits. Do not proceed until the user approves.

### Execute splits

For each group except the last, repeat this pattern:

**1. If aggregating files (e.g. `cli.py`) appear in the group, edit them to the intermediate state** — only include the additions relevant to this group. This keeps the split accurate.

**2. Split the selected files out of `@`:**
```sh
EDITOR=true jj split -- src/pdf/signatures.py src/pdf/commands/signatures.py tests/test_signatures.py src/pdf/cli.py
```
`EDITOR=true` bypasses the interactive editor. The selected files become a new commit inserted *before* `@`.

**3. Describe the split-off commit (it is now `@-`, the parent of the current working copy):**
```sh
jj describe @- -m "feat(signatures): add 2-up imposition command"
```

**4. If the aggregating file was edited to an intermediate state, restore it** to include the next feature's additions before the next split round.

Repeat steps 1–4 for each intermediate group.

### Final group

When only the last group's changes remain in `@`, commit them with `jj-do-commit` in Step 5 as normal.

### Verify after all splits

```sh
jj log -r '..@' --no-graph -T 'change_id.short() ++ " " ++ description.first_line() ++ "\n"'
```

Show the resulting commit chain to the user before moving on.

> **Commit ownership after splits — read before Step 5:**
> - Split-off commits (`@-`, `@--`, …) already have their descriptions set via `jj describe`. They are **done** — do NOT pass them to `jj-do-commit`.
> - `@` (the current working copy) contains the **last group's changes** and still has no description. `jj-do-commit` commits exactly `@`. Draft its message now in Step 3.
> - If you find yourself re-drafting a message for an earlier group after `jj-do-commit` ran, something has gone wrong — check `jj log` before continuing.

---

## Step 3 — Analyze and draft the commit message

Study the diff output. Use the format that matches the VCS detected in Step 1.

### Format: git / jj (Markdown)

```
<type>(<scope>): <short description>

### Changed

* <file-or-component>: <what changed and why>

### Added

* <file-or-component>: <description>

### Removed

* <file-or-component>: <description>

### Fixed

* <file-or-component>: <description>
```

### Format: fossil (Fossil Wiki)

Fossil's web UI always renders check-in comments as Fossil Wiki. `comment-format = wiki` is set on this repo so CLI commands render them the same way.

```
<type>(<scope>): <short description>

== Changed ==

  * <file-or-component>: <what changed and why>

== Added ==

  * <file-or-component>: <description>

== Removed ==

  * <file-or-component>: <description>

== Fixed ==

  * <file-or-component>: <description>
```

Heading syntax: `== Title ==` — spaces inside the `==` markers are required for Fossil Wiki to recognise the heading. List items: `  * item` — two leading spaces + asterisk + space, at the start of each line.

**Conventional Commits types:** `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`

**Rules (all VCS):**
- Omit sections that have no entries
- `<scope>` is optional — use it when changes are clearly scoped to one component/host/package
- Short description is imperative mood, lowercase, no trailing period, ≤72 chars total for the first line
- Body entries: one line per meaningful file or component change; skip auto-generated files
- If the argument hint was provided, use it to guide type/scope selection

**Fossil-only rules:**
- **Do not use angle brackets (`<` `>`) anywhere** — Fossil's comment verifier flags them. Use backticks for inline code/placeholders (e.g. `` `lot_code` `` not `<lot_code>`) and plain prose for everything else.
- **Do not use `###` Markdown headers** — use `== Section ==` Fossil Wiki headers instead.

**Show the draft to the user and ask for approval or edits before committing.**

### CHANGELOG check (feat and fix commits only)

If the commit type is `feat` or `fix`, verify that `CHANGELOG.md` has an entry under `## [Unreleased]`:

```sh
grep -A 20 '\[Unreleased\]' CHANGELOG.md | head -20
```

- If the `[Unreleased]` section is **empty** (nothing between it and the next `##`): stop, remind the user of the project's changelog rule (per CLAUDE.md), and ask them to add an entry before you commit.
- If entries **exist**: continue — assume they cover the current change.
- If `CHANGELOG.md` **does not exist** in this project: skip this check.

---

## Step 4 — Stage files (git only)

If the user approved and this is a git repo, confirm which files to `git add` if not already staged. Do not use `git add -A` or `git add .` without explicit user approval.

---

## Step 5 — Commit

Redirect the message via a heredoc directly to the script's stdin. Do **not** use `printf '%s' "..."` (triggers bash 5.2 newline-before-`#` warning) and do **not** use `cat <<'EOF' | do-commit` (pipeline triggers Claude Code's static path-validation warning):

```sh
do-commit <<'COMMITMSG'
<message>
COMMITMSG
```

Or call the VCS-specific script directly using the same heredoc redirect:

```sh
fossil-do-commit <<'COMMITMSG'
<message>
COMMITMSG
```

- `git-do-commit` — reads from stdin, runs `git commit -F -`
- `jj-do-commit` — reads from stdin, runs `jj commit --message "$msg"`
- `fossil-do-commit` — reads from stdin, writes to tmpfile, runs `fossil commit --no-verify-comment -M <tmpfile>`

---

## Step 6 — Confirm and optionally push

After a successful commit, show the new commit (e.g., `git log -1 --oneline` or `fossil timeline -n 1`).

**For git and jj:** Ask if the user wants to push. If yes, invoke the `/push` skill — it checks the SSH agent and shows what will be sent before pushing.

**For fossil:** Check if a remote is configured:
```sh
fossil remote list
```
Only offer to push if a remote is shown. If there is no remote (local-only repo), do NOT prompt to push — just confirm the commit succeeded.
