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

## Step 2 — Analyze the session for friction patterns

Look back over the current conversation for patterns that wasted tokens or required repeated manual steps:

- Commands you ran 3+ times with the same structure
- Multi-step sequences you had to orchestrate manually each time
- Information you had to re-derive that could be captured in a script
- Tool calls that could be replaced by a single local script invocation
- Subcommands or flags you had to remember and type out

## Step 3 — Propose improvements

For each identified pattern, propose ONE of:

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

| Type | Name | What it does | Replaces / reduces |
|---|---|---|---|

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
