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
  - Bash(fossil diff *)
  - Bash(fossil status *)
  - Bash(fossil timeline *)
  - Bash(fossil extras *)
  - Bash(fossil add *)
  - Bash(do-commit)
  - Bash(git-do-commit)
  - Bash(jj-do-commit)
  - Bash(fossil-do-commit)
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

---

## Step 3 — Analyze and draft the commit message

Study the diff output. Use the format that matches the VCS detected in Step 1.

### Format: all VCS (Markdown)

The Fossil repo has `comment-format = markdown` configured, so the same Markdown format works everywhere.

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

Include a blank line between each `###` heading and its first list item so Markdown renders the heading as a block before the list.

**Conventional Commits types:** `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`

**Rules:**
- Omit sections that have no entries
- `<scope>` is optional — use it when changes are clearly scoped to one component/host/package
- Short description is imperative mood, lowercase, no trailing period, ≤72 chars total for the first line
- Body entries: one line per meaningful file or component change; skip auto-generated files
- If the argument hint was provided, use it to guide type/scope selection

**Fossil-only rule:**
- **Do not use angle brackets (`<` `>`) anywhere** — Fossil's comment verifier flags them as malformed markup. Use backticks for inline code/placeholders (e.g. `` `lot_code` `` not `<lot_code>`) and plain prose for everything else.

**Show the draft to the user and ask for approval or edits before committing.**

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
