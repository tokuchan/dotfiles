---
name: install-package
description: Install a Nix package into this dotfiles repo. Use when the user asks to add, install, or enable a package on their NixOS system. Handles searching nixpkgs for the correct attribute name, choosing between system vs. home-manager config, and editing the right file.
user-invocable: true
allowed-tools:
  - Bash(hostname)
  - Bash(nix search *)
  - Bash(nix-env *)
  - Bash(grep *)
  - Bash(find *)
  - Bash(make *)
  - Bash(git diff *)
  - Bash(git status *)
  - Bash(git add *)
  - Read
  - Edit
  - Skill
---

# /install-package — Add a package to the NixOS dotfiles config

Arguments: `$ARGUMENTS`

The argument is the package name or description to install. If no argument was provided, ask the user what package they want to install.

---

## Step 1 — Resolve the hostname and config paths

Run `hostname` to get the machine name. The NixOS host configs live at:

```
nixos/hosts/<HOSTNAME>/configuration.nix   # system-level
nixos/hosts/<HOSTNAME>/home.nix            # user/home-manager level
```

If no matching host directory exists, tell the user and stop.

---

## Step 2 — Check for pre-existing uncommitted changes

Before touching any file, run:

```sh
git diff --stat nixos/hosts/<HOSTNAME>/home.nix nixos/hosts/<HOSTNAME>/configuration.nix
```

If either file has uncommitted changes, show the user a summary and ask whether to commit those changes first or proceed and bundle them into the same commit. Do not silently include unrelated changes.

---

## Step 3 — Search nixpkgs for the package

Run:

```sh
nix search nixpkgs <argument> 2>/dev/null | head -40
```

Parse the output to extract candidate attribute names (they look like `legacyPackages.x86_64-linux.<attrname>`). Present the top matches to the user and confirm which one to install. If the search returns nothing, try a broader term or ask the user to clarify.

**Also check** whether home-manager has a managed module for this program by grepping `home.nix` for the pattern `programs\.<name>`:

```sh
grep -n "^  programs\." nixos/hosts/<HOSTNAME>/home.nix
```

If a `programs.<pkgname>` block is already there (just disabled), offer to enable it instead of adding a raw package entry.

**Also check for a duplicate entry** — if the attribute name is already present in the target file, tell the user and stop:

```sh
grep -n "<attrname>" nixos/hosts/<HOSTNAME>/home.nix nixos/hosts/<HOSTNAME>/configuration.nix
```

---

## Step 4 — Choose system vs. user

Default to **user/home-manager** (`home.packages` in `home.nix`) for any user-facing CLI tool, editor, or utility. Only ask the user to choose if the package is clearly system-level infrastructure (a service, kernel module, hardware driver, or tool that must be available to root or before login).

If a home-manager `programs.<name>` module exists, prefer **managed program** over a raw `home.packages` entry.

---

## Step 5 — Edit the right file

### User package (unmanaged) — default
In `nixos/hosts/<HOSTNAME>/home.nix`, find the `home.packages = [` block (section `[62] Unmanaged Packages`) and add the entry. Use `pkgs.<attrname>` or `unstable.<attrname>` if the package was found via the unstable channel.

### System package
In `nixos/hosts/<HOSTNAME>/configuration.nix`, find the `environment.systemPackages = with pkgs; [` block and add the package attribute name.

### Managed program
In `home.nix`, add a `programs.<name>.enable = true;` stanza in the `[93] Managed Packages` section (or `[119] Managed Packages with Customizations` if you need to set options). Follow the existing pattern — one-liners go in the simple block, multi-option configs get their own `# [NNN] programs.<name>` section with matching TOC entry.

Show the user the exact diff before proceeding.

---

## Step 6 — Optionally dry-build and activate

Invoke the `/nix-rebuild` skill (if available) or follow its steps directly:

1. Ask if they want to validate with a dry build first.
2. Ask if they want to activate (`rebuild-switch`).

Do not run either without explicit user confirmation.

---

## Step 7 — Commit (and optionally push)

After the user is satisfied, invoke the `/commit` skill. It will:
- Detect VCS, inspect the diff, draft a Conventional Commits message
- Ask for approval before committing
- Offer to push after the commit

Do not duplicate commit logic here — delegate entirely to `/commit`.

---

## Notes

- The TOC convention uses `# [NN] Section Name` markers. When adding a new managed-program section, pick the next available number and add a matching entry in the Contents comment near the top of the file.
- Packages with `unstable.` prefix come from the `nixos-unstable` flake input, which is threaded in as `unstable` via `extraSpecialArgs`. Only use `unstable.` if the stable channel version is too old or the package isn't in stable.
- `home.packages` entries use bare `pkgs.<attrname>` (no `with pkgs;`). The `environment.systemPackages` block uses `with pkgs;` so entries there are unqualified.
- If the package requires `nixpkgs.config.allowUnfree`, check whether it's already in the `allowUnfreePredicate` list in `configuration.nix` section `[50]` and add it if needed.
