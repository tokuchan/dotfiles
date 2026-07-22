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

@test "progress bar persists a 100% completion frame for both counted phases" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --progress-bar
  # Each counted phase (stale-symlink sweep, activation-drift check)
  # explicitly redraws and keeps a final 100% "done" frame on screen
  # (finish_progress only appends a newline, it no longer erases the
  # last frame) -- exactly once per phase, regardless of whether that
  # phase's last Kit also happened to print a warning.
  [ "$(printf '%s' "$output" | grep -o '100% ([0-9]*/[0-9]*) done' | wc -l)" -eq 2 ]
}

@test "the last thing printed is a persisted 100% completion frame, not erased" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --progress-bar
  [[ "${lines[-1]}" == *"100%"* ]]
  [[ "${lines[-1]}" == *"done"* ]]
}

# Counts non-overlapping occurrences of $2 in $1 using pure bash string
# matching -- grep chokes on literal \r/ESC bytes in the search pattern
# depending on which grep implementation is on PATH (confirmed: ugrep
# 7.5.0 errors out trying to parse \033[K as a bracket expression, fixed
# or not), so this sidesteps that entirely rather than depending on a
# specific grep's escape handling.
count_occurrences() {
  local rest="$1" sub="$2" count=0
  while [[ "$rest" == *"$sub"* ]]; do
    count=$((count + 1))
    rest="${rest#*"$sub"}"
  done
  printf '%s' "$count"
}

@test "every WARNING line clears any in-progress bar frame first" {
  run env PATH="$STUB_DIR:$PATH" RUN_ROOT="$REPO_ROOT" sh "$CHECK_MAIN" --progress-bar
  # Regression for the original bug report: draw_progress's bare \r
  # never ends its line with a real newline, so a WARNING printed right
  # after it used to land on the same physical line (e.g.
  # "...claudeWARNING: ..."), which is what actually produced the
  # visibly scrambled/out-of-order-looking bar. progress_warn now
  # always clears (\r\033[K) immediately before every single WARNING --
  # verify that prefix precedes every one of them, not just some.
  total_warnings="$(count_occurrences "$output" "WARNING")"
  [ "$total_warnings" -gt 0 ]
  cleared_warnings="$(count_occurrences "$output" "$(printf '\r\033[K')WARNING")"
  [ "$cleared_warnings" -eq "$total_warnings" ]
}
