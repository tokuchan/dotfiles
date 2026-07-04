---
name: nix-search
description: Search nixpkgs for a package and return the chosen attribute name. Use before adding a package to find the correct attrname.
user-invocable: true
allowed-tools:
  - Bash(nix search *)
---

# /nix-search — Find a package in nixpkgs

Arguments: `$ARGUMENTS`

The argument is the search term. If none provided, ask the user what to search for.

---

## Step 1 — Search stable channel

```sh
nix search nixpkgs <argument> 2>/dev/null | head -40
```

Parse the output. Attribute names appear as `legacyPackages.x86_64-linux.<attrname>`. Extract and list the top candidates with their version and description.

If no results, broaden the term (drop qualifiers, try synonyms) and try once more before asking the user to clarify.

---

## Step 2 — Check unstable channel

If the stable result looks stale (version is much older than expected) or nothing was found in stable, also run:

```sh
nix search nixpkgs#nixos-unstable <argument> 2>/dev/null | head -20
```

Flag any unstable-only packages clearly — they require `unstable.<attrname>` syntax in `home.nix`.

---

## Step 3 — Present results and confirm

Show a numbered list. Ask the user to pick one (or enter a custom attrname).

Return the chosen attribute name so the caller can use it.
