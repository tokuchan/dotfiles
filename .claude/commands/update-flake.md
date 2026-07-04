---
name: update-flake
description: Update flake.lock to the latest nixpkgs and other inputs, validate with a dry-build, and commit the result.
user-invocable: true
allowed-tools:
  - Bash(make *)
  - Bash(git diff *)
  - Bash(git log *)
  - Skill
---

# /update-flake — Update flake inputs and validate

Arguments: `$ARGUMENTS`

Optional argument: a specific input name to update (e.g. `nixpkgs`). If omitted, all inputs are updated.

---

## Step 1 — Update flake.lock

```sh
make asgard-nix-update
```

This runs `nixos-rebuild --update-input` (or `nix flake update`) and rewrites `flake.lock`.

---

## Step 2 — Show what changed

```sh
git diff nixos/flake.lock
```

Parse the diff to extract which inputs changed and their old → new revisions. Present a human-readable summary, e.g.:

```
nixpkgs:       abc1234 → def5678  (nixos-25.11, 3 days newer)
home-manager:  111aaaa → 222bbbb
unstable:      no change
```

If nothing changed, tell the user and stop.

---

## Step 3 — Validate

Invoke the `/nix-rebuild` skill (dry-build only is fine here unless the user wants to activate).

If the dry-build fails, show the error. Offer to revert `flake.lock`:

```sh
git checkout nixos/flake.lock
```

---

## Step 4 — Commit

Invoke the `/commit` skill. The commit message scope should be `flake` and the type `chore`.
