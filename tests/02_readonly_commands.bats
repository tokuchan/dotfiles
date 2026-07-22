#!/usr/bin/env bats
# Actually runs the commands that are genuinely read-only (no writes to
# $HOME, no flake.lock/nix store mutation, no rebuild/activation). Anything
# that mutates gets syntax-checked only (see 01_commands_syntax.bats), never
# executed for real by this suite.

REPO_ROOT="$BATS_TEST_DIRNAME/.."
DOTFILES="$REPO_ROOT/dotfiles"

@test "host name exits 0 and prints a name" {
  run "$DOTFILES" host name
  [ "$status" -eq 0 ]
  [ -n "$output" ]
}

@test "status exits 0" {
  run "$DOTFILES" status
  [ "$status" -eq 0 ]
}

@test "kit list exits 0 and includes known kits" {
  run "$DOTFILES" kit list
  [ "$status" -eq 0 ]
  [[ "$output" == *"fish"* ]]
  [[ "$output" == *"nushell"* ]]
}

@test "--list-commands exits 0" {
  run "$DOTFILES" --list-commands
  [ "$status" -eq 0 ]
}

@test "--help exits 0" {
  run "$DOTFILES" --help
  [ "$status" -eq 0 ]
}
