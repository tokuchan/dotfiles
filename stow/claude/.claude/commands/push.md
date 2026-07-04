---
name: push
description: Push commits to the remote. Checks SSH agent first and prompts if the key is missing. Works with git, jj, and fossil.
user-invocable: true
allowed-tools:
  - Bash(repo-info)
  - Bash(ssh-add *)
  - Bash(git push *)
  - Bash(git log *)
  - Bash(git remote *)
  - Bash(jj git push *)
  - Bash(jj log *)
  - Bash(fossil push *)
  - Bash(fossil timeline *)
---

# /push — Push commits to the remote

Arguments: `$ARGUMENTS`

Optional argument: remote name or branch (passed through to the push command).

---

## Step 1 — Detect the VCS

Run `repo-info`. Output is `<vcs-type> <root-path>`. Stop if it fails.

---

## Step 2 — Check SSH agent (git and jj only)

For `git` or `jj`, run:

```sh
ssh-add -l
```

**If no identities are listed:**
Ask the user to run:
```
! ssh-add ~/.ssh/id_ed25519
```
Wait for confirmation before proceeding.

**If a key is listed but the push later fails with "agent refused operation":**
This machine uses the GPG agent as its SSH agent (`SSH_AUTH_SOCK` → `S.gpg-agent.ssh`). The agent needs a TTY for pinentry. Ask the user to run:
```
! gpg-connect-agent updatestartuptty /bye
```
Then retry the push. This reattaches the GPG agent to the current terminal so it can prompt for the key passphrase.

If identities are listed, proceed.

---

## Step 3 — Show what will be pushed

### git
```sh
git log @{u}..HEAD --oneline
```
If no upstream is set, show `git log origin/HEAD..HEAD --oneline` or the last 3 commits.

### jj
```sh
jj log -r 'remote_bookmarks()..@' --no-graph
```

### fossil
```sh
fossil timeline -n 5
```

Show the commits that will be pushed so the user can confirm there are no surprises.

---

## Step 4 — Push

Ask the user to confirm, then push:

### git
```sh
git push $ARGUMENTS
```

### jj
```sh
jj git push $ARGUMENTS
```

### fossil
```sh
fossil push $ARGUMENTS
```

Report success or surface the error clearly.
