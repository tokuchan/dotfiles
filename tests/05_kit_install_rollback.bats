#!/usr/bin/env bats
# Regression tests for kit install/remove's rollback-on-interrupt-or-
# failure behavior. `kit install`/`kit remove` call
# "${RUN_ROOT}/dotfiles" by absolute path (not via PATH lookup), so a
# PATH-based stub can't intercept it -- these use a full fixture
# RUN_ROOT with a fake `dotfiles` script standing in for the real one,
# which lets us deterministically force the activation step (the fake
# "host rebuild-switch") and the stow step to succeed or fail without
# ever touching real Nix, real containers, or the real repo.
#
# The SIGINT path (Ctrl-C mid-rebuild) that motivated this isn't
# covered here -- consistent with docs/adr/0011 and how host check's
# own signal handling was verified, that needs a job-control shell
# (`set -m`) to avoid bash's "backgrounded jobs ignore SIGINT" rule,
# and is left to manual verification.

REPO_ROOT="$BATS_TEST_DIRNAME/.."
INSTALL_MAIN="$REPO_ROOT/commands/kit/install/main.sh"
REMOVE_MAIN="$REPO_ROOT/commands/kit/remove/main.sh"

setup() {
  FIXTURE="$(mktemp -d)"
  mkdir -p "$FIXTURE/hosts/testhost/nix"
  mkdir -p "$FIXTURE/kits/testkit"
  mkdir -p "$FIXTURE/bin"
  # Isolates $HOME too, not just RUN_ROOT: if this machine's own `stow`
  # is >= 2.4.1, kit install/remove's Host Stow Fast Path (docs/adr/0012)
  # calls it directly against the real $HOME unless overridden here --
  # confirmed the hard way, a stray symlink actually landed in the real
  # ~/.config during development of these tests.
  mkdir -p "$FIXTURE/home"
  : > "$FIXTURE/hosts/testhost/nix/configuration.nix"
  cat > "$FIXTURE/kits/simple-kits.nix" <<'EOF'
{ names = [ ]; }
EOF

  # These tests are about rollback behavior around the fake dotfiles's
  # "host rebuild-switch"/stow branches below, not about the Host Stow
  # Fast Path itself (see tests/06 for that) -- a fake, deliberately
  # old `stow` on PATH forces every call through that fake dotfiles
  # container path uniformly, regardless of what real stow (if any)
  # this machine happens to have.
  cat > "$FIXTURE/bin/stow" <<'EOF'
#!/bin/sh
if [ "$1" = "--version" ]; then
  echo "stow (GNU Stow) version 2.3.1"
  exit 0
fi
exit 0
EOF
  chmod +x "$FIXTURE/bin/stow"

  # Stands in for the real `dotfiles` (a symlink to .run/run.sh) --
  # kit install/remove call "${RUN_ROOT}/dotfiles host name" and
  # "${RUN_ROOT}/dotfiles host rebuild-switch" directly, plus the stow
  # step via "${RUN_ROOT}/dotfiles --mirror ... stow ...".
  cat > "$FIXTURE/dotfiles" <<'EOF'
#!/bin/sh
case "$*" in
  "host name") echo "testhost" ;;
  "host rebuild-switch") exit "${REBUILD_EXIT_CODE:-0}" ;;
  *stow*) exit "${STOW_EXIT_CODE:-0}" ;;
  *) exit 0 ;;
esac
EOF
  chmod +x "$FIXTURE/dotfiles"
}

teardown() {
  rm -rf "$FIXTURE"
}

write_kits_nix() {
  cat > "$FIXTURE/hosts/testhost/nix/kits.nix" <<EOF
{
  enabledKits = [ $1 ];
  excludedKits = [ ];
}
EOF
}

@test "kit install: kits.nix keeps the Kit enabled when rebuild-switch succeeds" {
  write_kits_nix ""
  REBUILD_EXIT_CODE=0 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -eq 0 ]
  grep -q '"testkit"' "$FIXTURE/hosts/testhost/nix/kits.nix"
}

@test "kit install: kits.nix is rolled back when rebuild-switch fails" {
  write_kits_nix ""
  REBUILD_EXIT_CODE=1 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -ne 0 ]
  ! grep -q '"testkit"' "$FIXTURE/hosts/testhost/nix/kits.nix"
  [[ "$output" == *"Rolled back"* ]]
}

@test "kit install: a later stow failure does NOT roll back kits.nix (activation already succeeded)" {
  mkdir -p "$FIXTURE/kits/testkit/stow/dot-config/testkit"
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/config"
  write_kits_nix ""
  REBUILD_EXIT_CODE=0 STOW_EXIT_CODE=1 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -ne 0 ]
  # The Kit is genuinely active now (rebuild-switch succeeded) --
  # rolling kits.nix back here would claim "disabled" while the system
  # says "enabled", the exact opposite-drift bug this design avoids.
  grep -q '"testkit"' "$FIXTURE/hosts/testhost/nix/kits.nix"
  [[ "$output" != *"Rolled back"* ]]
}

@test "kit install: announces the whole-system rebuild before running it" {
  write_kits_nix ""
  REBUILD_EXIT_CODE=0 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [[ "$output" == *"whole-system rebuild"* ]]
}

@test "kit remove: kits.nix keeps the Kit disabled when rebuild-switch succeeds" {
  write_kits_nix '"testkit"'
  REBUILD_EXIT_CODE=0 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$REMOVE_MAIN" testkit
  [ "$status" -eq 0 ]
  # Remove moves the name enabledKits -> excludedKits (pre-existing
  # behavior, not something this fix changed) -- "testkit" legitimately
  # still appears in the file, just not on the enabledKits line.
  ! grep 'enabledKits' "$FIXTURE/hosts/testhost/nix/kits.nix" | grep -q '"testkit"'
}

@test "kit remove: kits.nix is rolled back when rebuild-switch fails" {
  write_kits_nix '"testkit"'
  REBUILD_EXIT_CODE=1 run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$REMOVE_MAIN" testkit
  [ "$status" -ne 0 ]
  grep 'enabledKits' "$FIXTURE/hosts/testhost/nix/kits.nix" | grep -q '"testkit"'
  [[ "$output" == *"Rolled back"* ]]
}
