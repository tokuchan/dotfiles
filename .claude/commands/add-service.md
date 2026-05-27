---
name: add-service
description: Add a NixOS system service to configuration.nix. Handles NixOS module discovery, environmentFile secrets, firewall rules, and Tailscale-only access. Composes with /add-secret, /nix-rebuild, and /commit.
user-invocable: true
allowed-tools:
  - Bash(hostname)
  - Bash(nix search *)
  - Bash(grep *)
  - Bash(find *)
  - Bash(git diff *)
  - Bash(git status *)
  - Read
  - Edit
  - Skill
---

# /add-service — Add a NixOS system service

Arguments: `$ARGUMENTS`

The argument is the service name or description. If not provided, ask.

---

## Step 1 — Resolve the host config path

Run `hostname`. The system config lives at `nixos/hosts/<HOSTNAME>/configuration.nix`.

---

## Step 2 — Check for pre-existing uncommitted changes

```sh
git diff --stat nixos/hosts/<HOSTNAME>/configuration.nix
```

If there are uncommitted changes, show a summary and ask whether to commit them first or bundle them.

---

## Step 3 — Discover the NixOS module

Check whether a `services.<name>` module exists:

```sh
nix eval --impure --expr \
  'let n = import <nixpkgs/nixos> { configuration = {}; }; in builtins.hasAttr "<name>" n.options.services' \
  2>/dev/null
```

If the module exists, fetch its available options:

```sh
nix eval --impure --expr \
  'let n = import <nixpkgs/nixos> { configuration = {}; }; in builtins.attrNames n.options.services.<name>' \
  2>/dev/null
```

Look for key options: `enable`, `port`, `host`, `openFirewall`, `environmentFile`, `settings`, `dataDir`.

If no NixOS module exists, the service will need a custom `systemd.services.<name>` block — note this and ask the user for the package and startup command.

---

## Step 4 — Gather requirements

Ask (or infer from the service name/description):

1. **Port(s)** — what TCP ports does the service listen on?
2. **Secrets** — does it need an API key or password (→ `environmentFile`)?
3. **Access** — localhost only, Tailscale only, or public?
4. **Options** — any non-default settings (e.g. `acceleration`, `dataDir`, custom config)?

---

## Step 5 — Edit configuration.nix

Read the file to find the services section (near `services.jellyfin` or `services.ollama`). Insert the new service block there.

### Pattern for a simple service
```nix
services.<name> = {
  enable = true;
  port = <port>;
};
```

### Pattern with secrets
```nix
services.<name> = {
  enable = true;
  environmentFile = "/etc/<name>/secrets.env";
};
```

### Pattern with Tailscale-only firewall
```nix
# Allow <name> only over Tailscale — blocked on all public interfaces
networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ <port> ];
```

**Check for an existing `networking.firewall.interfaces."tailscale0"` block** before adding a new one — append to its port list rather than creating a duplicate.

Show the user the exact diff before proceeding.

---

## Step 6 — Create secrets file if needed

If the service needs an `environmentFile`, invoke the `/add-secret` skill with the target path (e.g. `/etc/<name>/secrets.env`).

---

## Step 7 — Build and activate

Invoke the `/nix-rebuild` skill.

---

## Step 8 — Commit

Invoke the `/commit` skill.
