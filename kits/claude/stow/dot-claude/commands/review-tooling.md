---
description: Analyze current session for repetitive patterns, then propose new skills, scripts, and Makefile targets to reduce token usage. Show an implementation plan before writing anything.
allowed-tools:
  - Bash
  - Read
---

# /review-tooling — Audit and improve the tooling layer

## Step 1 — Snapshot current state

Run the snapshot tool to get a full picture of what already exists:

```sh
tooling-review
```

This outputs: existing skills (with descriptions and allowed tools), local scripts in `~/.local/bin/`, Makefile targets in the current directory, and the first 60 lines of CLAUDE.md.

## Step 2 — Analyze the session along three tracks

Scan the current conversation for each track independently.

### Track A — Friction patterns (repeated manual work)

- Commands run 3+ times with the same structure
- Multi-step sequences orchestrated manually each time
- Information re-derived that could be captured in a script
- Subcommands or flags that had to be remembered and typed out

### Track B — Consolidation opportunities

Look for 2+ commands that always appear together in a fixed sequence. These are candidates for a single script that wraps the whole sequence. Ask: "Could one call replace all of this?"

Examples:
- `jj diff --stat` followed by reading files and drafting messages → could be a `jj-summarize-changes` script
- `make test && make lint` always run back-to-back → already a `make gate` candidate

### Track C — Tool-first gaps

Compare the raw shell commands and Bash tool calls made during this session against the Step 1 snapshot. Flag every case where an existing script or skill was available but a raw command sequence was used instead.

Ask for each identified gap: "What tool should have been called here, and what stopped me from using it?"

These gaps are the highest-priority findings — they reveal where the AI's tool awareness broke down.

## Step 3 — Propose improvements

**Before proposing anything:** cross-check against the Step 1 snapshot. If a similar tool already exists, propose an improvement to it rather than a new one.

For each finding, propose ONE of:

1. **New local script** (`~/.local/bin/<name>`) — for sequences of shell commands that produce structured output or automate a workflow. Scripts run locally and cost nothing.

2. **New Makefile target** — for repo-specific build/test/workflow steps. Prefix with `nix-` if it wraps a Nix dev shell command. Add `## Description` for help output.

3. **New skill** (`~/.claude/commands/<name>.md`) — only when the AI needs to make decisions or interpret output. Keep skills thin: they should call local scripts, not replicate shell logic inline.

4. **Improvement to an existing skill/script** — if a current tool is close but missing something.

**Separation principle:**
- Global tools (scripts, skills) go in `~/.local/bin/` and `~/.claude/commands/` — they work in any repo
- Repo-specific tools go in the `Makefile` — they live with the code

**Composability principle:**
- Keep skills small and single-purpose
- Skills call scripts; scripts don't call skills
- Prefer many focused tools over a few complex ones

## Step 4 — Show the implementation plan

List each proposed change as a table or bulleted list:

| Type | Name | What it does | Track | Replaces / reduces |
|---|---|---|---|---|

Do NOT implement anything yet. Wait for the user to approve or adjust the plan.

## Step 5 — Implement (after approval)

Once the user approves, implement the changes in this order:
1. Local scripts (create + `chmod +x`)
2. Makefile targets
3. New skills
4. Modifications to existing skills/scripts

After implementing, commit the changes:
- Scripts/skills in dotfiles → commit to the dotfiles repo via `/commit`
- Makefile/repo changes → commit to the project repo via `/commit`

## Step 6 — Enforce tool-first in future sessions

Check whether `~/.claude/CLAUDE.md` already contains a tool-first rule (grep for "tooling-review" or "tool-first").

If the rule is absent, append the following block to `~/.claude/CLAUDE.md` (create the file if it doesn't exist):

```markdown
## Tool-first workflow

Before proposing or running any multi-step shell sequence, check the `tooling-review`
snapshot for an existing tool. Prefer invoking a script or skill over raw shell commands —
it costs fewer tokens, keeps workflows repeatable, and surfaces existing tools to the user.

Run `tooling-review` at the start of sessions where tooling work is expected.
```

If the rule is already present, skip this step.
