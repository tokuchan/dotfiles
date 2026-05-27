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

If the output is `The agent has no identities` or contains an error:

1. Tell the user their SSH key is not loaded.
2. Ask them to run:
   ```
   ! ssh-add ~/.ssh/id_ed25519
   ```
3. Wait for them to confirm before proceeding. Do not attempt the push with a missing key — it will fail with a confusing error.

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
