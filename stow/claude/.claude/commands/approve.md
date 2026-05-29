---
description: Update approval test snapshots — runs the full approval cycle (generate + verify) and reports which files changed.
allowed-tools:
  - Bash
---

# /approve — Update approval test snapshots

Run the full approval cycle: build, regenerate `.approved.txt` files, verify they all pass, then report what changed.

## Step 1 — Detect the repo and available targets

```sh
repo-info
```

If in a repo with a `Makefile`, check for a `nix-approve` target:

```sh
grep -q '^nix-approve:' Makefile 2>/dev/null && echo "has nix-approve"
```

## Step 2 — Run the approval cycle

**If `nix-approve` target exists:**
```sh
make nix-approve
```

**Otherwise**, run `approval-cycle` directly (it loads `.env` automatically):
```sh
approval-cycle
```

Pass any additional arguments through (e.g., test filter: `/approve [receipt]`):
```sh
approval-cycle ./build/test_approval "<args>"
```

## Step 3 — Report

Show the output of the cycle. If approved files changed, list them. If nothing changed, say so.

If the cycle fails (tests don't pass after approval), show the failure output — do not suppress errors.
