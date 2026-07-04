---
name: nix-rebuild
description: Dry-build and/or activate the NixOS configuration. Use to validate or apply changes to nixos/hosts/<host>/configuration.nix or home.nix.
user-invocable: true
allowed-tools:
  - Bash(hostname)
  - Bash(make *)
---

# /nix-rebuild — Build and optionally activate the NixOS config

Arguments: `$ARGUMENTS`

Optional argument: `dry` to skip the activate prompt, `switch` to skip the dry-build and go straight to activation.

---

## Step 1 — Resolve the host target

Run `hostname` to confirm the host is `Asgard`. The make target is `asgard-nix-*`.

If the hostname doesn't match any known host, tell the user and stop.

---

## Step 2 — Dry-build

Unless `$ARGUMENTS` is `switch`, run:

```sh
make asgard-nix-dry-build
```

Show the output. If it fails (non-zero exit), show the error and stop — do not proceed to activation.

If `$ARGUMENTS` is `dry`, stop here after reporting success.

---

## Step 3 — Activate

Ask the user if they want to activate now:

```sh
make asgard-nix-rebuild-switch
```

Do not run without explicit confirmation. Report the new system path on success.
