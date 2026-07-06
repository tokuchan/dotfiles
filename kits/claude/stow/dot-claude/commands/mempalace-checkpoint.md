---
name: mempalace-checkpoint
description: Save session content to MemPalace — AAAK diary entry + optional drawers. Use at session end or when the stop-hook fires.
user-invocable: true
allowed-tools:
  - ToolSearch
  - mcp__mempalace__mempalace_diary_write
  - mcp__mempalace__mempalace_add_drawer
---

# /mempalace-checkpoint

Arguments: `$ARGUMENTS` (optional topic tag)

**Step 1** — Load: `ToolSearch select:mcp__mempalace__mempalace_diary_write,mcp__mempalace__mempalace_add_drawer`

**Step 2** — `mempalace_diary_write` (agent_name: `claude-code`, topic: arg or inferred):
```
SESSION:YYYY-MM-DD|<topic>
TASK: <what was asked>
WORK: <what was done — files, triples, decisions>
LEARNED: <non-obvious discoveries, schema surprises, gotchas>
NEXT: <open threads> (omit if none)
★★ (1–5 stars)
```
Compressed — abbreviations and `→` fine. Under 15 lines.

**Step 3** — `mempalace_add_drawer` for any verbatim artifacts worth keeping (SQL, code, decisions with rationale). Skip if session was purely exploratory. Fields: wing (project or `general`), room, content (verbatim, never summarise), added_by: `claude-code`.

**Step 4** — One-line confirm: diary topic + drawer(s) filed (if any).
