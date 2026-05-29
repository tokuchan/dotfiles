---
name: mempalace-kg
description: MemPalace KG operations — add, query, and fix triples. Loads all KG tools upfront, no per-tool ToolSearch mid-workflow.
user-invocable: true
allowed-tools:
  - ToolSearch
  - mcp__mempalace__mempalace_kg_add
  - mcp__mempalace__mempalace_kg_query
  - mcp__mempalace__mempalace_kg_invalidate
  - mcp__mempalace__mempalace_kg_stats
  - Read
  - Bash
---

# /mempalace-kg

Arguments: `$ARGUMENTS` — `add <source>` | `query <entity>` | `audit` | `fix` | infer from context

**Step 1** — Load: `ToolSearch select:mcp__mempalace__mempalace_kg_add,mcp__mempalace__mempalace_kg_query,mcp__mempalace__mempalace_kg_invalidate,mcp__mempalace__mempalace_kg_stats`

**Step 2** — Execute:

- **add**: Read source files. Batch `kg_add` in parallel (≤12/msg). Use hyphens in entity names (`lot-code` not `lot_code`/`lot code` — KG normalises underscores to spaces, breaking linkage).

- **query**: Call `kg_query` for each entity in parallel. Flag objects that should link to a known entity but use inconsistent formatting.

- **audit**: `kg_stats` first, then query all known entities in parallel. Look for: wrong formatting (spaces/underscores vs hyphens), lumped objects that should be split, orphaned nodes.

- **fix**: `kg_invalidate` + `kg_add` replacement in parallel per bad triple.

**Step 3** — Report triples added/fixed/queried; note remaining issues.
