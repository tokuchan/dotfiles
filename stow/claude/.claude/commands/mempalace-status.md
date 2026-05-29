---
name: mempalace-status
description: MemPalace state — wing/room/drawer counts, KG stats, graph connectivity. No mempalace instructions round-trip.
user-invocable: true
allowed-tools:
  - ToolSearch
  - mcp__mempalace__mempalace_status
  - mcp__mempalace__mempalace_kg_stats
  - mcp__mempalace__mempalace_graph_stats
---

# /mempalace-status

**Step 1** — Load: `ToolSearch select:mcp__mempalace__mempalace_status,mcp__mempalace__mempalace_kg_stats,mcp__mempalace__mempalace_graph_stats`

**Step 2** — Call all three in parallel.

**Step 3** — Display:
- **Palace**: X wings, Y rooms, Z drawers — wing breakdown (name: count)
- **KG**: X entities, Y triples — relationship types if any
- **Graph**: X rooms, Y tunnel connections

**Step 4** — Suggest:
- No drawers → `/mempalace:mine`
- Drawers but no KG → `/mempalace-kg`
- Both → `/mempalace:search`
