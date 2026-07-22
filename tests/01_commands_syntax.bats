#!/usr/bin/env bats
# Syntax-check every project command script. This is the only safe way to
# smoke-test the destructive/mutating commands (rebuild-*, gc, update, kit
# install/remove, stow, fmt) -- we never want a test suite actually running
# nixos-rebuild switch or nix-env -e for real. Environment-independent: no
# network, no $HOME writes, no flake evaluation.
#
# Only the top-level commands/ tree (this project's own command scripts),
# never .run/ -- that's the vendored run.sh engine, a separate repo.

REPO_ROOT="$BATS_TEST_DIRNAME/.."

@test "commands/host/build/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/build/main.sh"; }
@test "commands/host/check/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/check/main.sh"; }
@test "commands/host/dry-build/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/dry-build/main.sh"; }
@test "commands/host/edit/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/edit/main.sh"; }
@test "commands/host/fmt/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/fmt/main.sh"; }
@test "commands/host/gc/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/gc/main.sh"; }
@test "commands/host/name/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/name/main.sh"; }
@test "commands/host/new/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/new/main.sh"; }
@test "commands/host/optimise/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/optimise/main.sh"; }
@test "commands/host/rebuild-boot/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/rebuild-boot/main.sh"; }
@test "commands/host/rebuild-switch/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/rebuild-switch/main.sh"; }
@test "commands/host/rebuild-test/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/rebuild-test/main.sh"; }
@test "commands/host/update/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/host/update/main.sh"; }
@test "commands/kit/install/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/kit/install/main.sh"; }
@test "commands/kit/list/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/kit/list/main.sh"; }
@test "commands/kit/remove/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/kit/remove/main.sh"; }
@test "commands/pull/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/pull/main.sh"; }
@test "commands/status/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/status/main.sh"; }
@test "commands/stow/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/stow/main.sh"; }
@test "commands/test/main.sh has valid sh syntax" { sh -n "$REPO_ROOT/commands/test/main.sh"; }

@test "no commands/**/main.sh files are missing from this syntax check" {
  # Guards the list above itself -- fails if a new command script is added
  # without a matching @test.
  expected=20
  actual="$(find "$REPO_ROOT/commands" -name main.sh | wc -l)"
  [ "$actual" -eq "$expected" ]
}
