#!/usr/bin/env bats
# Regression tests for --progress-bar/--no-progress-bar on
# `dotfiles host check` (commands/host/check/main.sh). Stubs `nix` so
# these are fast and environment-independent -- a real `nix flake check`
# needs the spacemacs Kit's self-referential dotfiles input over SSH,
# an environment dependency out of scope for this suite (docs/adr/0011)
# -- while still exercising the real stale-symlink and activation-drift
# phases against this repo's actual kits/ and hosts/Asgard trees.

REPO_ROOT="$BATS_TEST_DIRNAME/.."
CHECK_MAIN="$REPO_ROOT/commands/host/check/main.sh"

setup() {
  STUB_DIR="$(mktemp -d)"
  cat > "$STUB_DIR/nix" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$STUB_DIR/nix"
}

teardown() {
  rm -rf "$STUB_DIR"
}

@test "an unrecognized flag exits 1 with a usage message, before touching nix" {
  run env RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --bogus-flag
  [ "$status" -eq 1 ]
  [[ "$output" == *"usage: dotfiles host check"* ]]
}

@test "--no-progress-bar prints no phase headers or percentage bar" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --no-progress-bar
  [[ "$output" != *"==>"* ]]
  [[ "$output" != *"%"* ]]
}

@test "--progress-bar prints all three phase headers and a percentage bar" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --progress-bar
  [[ "$output" == *"==> [1/3]"* ]]
  [[ "$output" == *"==> [2/3]"* ]]
  [[ "$output" == *"==> [3/3]"* ]]
  [[ "$output" == *"%"* ]]
}

@test "progress bar reaches 100% for both counted phases" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --progress-bar
  # Once per counted phase (stale-symlink sweep, activation-drift check).
  [ "$(printf '%s' "$output" | grep -o '100%' | wc -l)" -eq 2 ]
}
