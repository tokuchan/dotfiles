---
name: add-secret
description: Create a secrets file outside the git repo with restricted permissions (mode 600, owned by root). Use for service EnvironmentFile paths like /etc/myservice/secrets.env.
user-invocable: true
allowed-tools:
  - Bash(sudo install *)
  - Bash(sudo chmod *)
  - Bash(sudo chown *)
  - Bash(sudo tee *)
  - Bash(sudo mkdir *)
  - Bash(ls *)
---

# /add-secret — Create a restricted secrets file

Arguments: `$ARGUMENTS`

Expected argument: the target path (e.g. `/etc/litellm/secrets.env`). If not provided, ask.

---

## Step 1 — Confirm the path

Show the user the full path. Remind them this file will NOT be tracked in git — they are responsible for backing it up (e.g. a password manager or private store).

---

## Step 2 — Check for existing file

```sh
ls -la <path>
```

If the file already exists, show its current permissions and content (redacting values after `=`). Ask whether to overwrite or append.

---

## Step 3 — Create the file

```sh
sudo install -Dm600 /dev/null <path>
```

This creates the file (and parent directories) with mode 600, owned by root.

---

## Step 4 — Populate the file

Ask the user what key-value pairs to add (format: `KEY=value`, one per line). For sensitive values, remind them not to paste real secrets into the chat — instead offer to open the file for direct editing:

```sh
sudo -e <path>     # uses $EDITOR (or SUDO_EDITOR)
```

Or they can fill it in themselves after this skill exits.

---

## Step 5 — Verify

```sh
ls -la <path>
sudo cat <path> | sed 's/=.*/=<redacted>/'
```

Confirm the file exists with mode 600 and the expected keys are present (values redacted).
