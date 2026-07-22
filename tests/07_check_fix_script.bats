#!/usr/bin/env bats
# Regression tests for `dotfiles host check`'s generated fix script:
# consolidates every stale/broken-symlink WARNING into a `rm --` line
# in a reviewable script instead of leaving the user to copy each path
# out of the warning text by hand. A real file blocking a Kit's stow
# target is deliberately NOT auto-removed (may hold real data) --
# commented as "MANUAL" instead.
#
# Stubs `nix` (phase 1) and `dotfiles` (the host-name lookup) the same
# way tests/04's progress-bar suite does, and isolates HOME *and*
# TMPDIR -- the fix script lives at a fixed path under
# ${TMPDIR:-/tmp}, and this suite must never read or clobber whatever a
# real `dotfiles host check` run left there on the machine running it.

REPO_ROOT="$BATS_TEST_DIRNAME/.."
CHECK_MAIN="$REPO_ROOT/commands/host/check/main.sh"

setup() {
  FIXTURE="$(mktemp -d)"
  mkdir -p "$FIXTURE/hosts/testhost/nix"
  mkdir -p "$FIXTURE/kits/testkit/stow/dot-config/testkit"
  mkdir -p "$FIXTURE/home/.config/testkit"
  mkdir -p "$FIXTURE/tmp"
  mkdir -p "$FIXTURE/bin"

  : > "$FIXTURE/hosts/testhost/nix/configuration.nix"
  cat > "$FIXTURE/hosts/testhost/nix/kits.nix" <<'EOF'
{
  enabledKits = [ ];
  excludedKits = [ ];
}
EOF
  cat > "$FIXTURE/kits/default-kits.nix" <<'EOF'
{ defaultKits = [ ]; }
EOF
  cat > "$FIXTURE/kits/simple-kits.nix" <<'EOF'
{ names = [ ]; }
EOF

  cat > "$FIXTURE/bin/nix" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$FIXTURE/bin/nix"

  cat > "$FIXTURE/dotfiles" <<'EOF'
#!/bin/sh
case "$*" in
  "host name") echo "testhost" ;;
  *) exit 0 ;;
esac
EOF
  chmod +x "$FIXTURE/dotfiles"

  FIX_SCRIPT="$FIXTURE/tmp/dotfiles-check-fixes.sh"
}

teardown() {
  rm -rf "$FIXTURE"
}

run_check() {
  run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" TMPDIR="$FIXTURE/tmp" \
    sh "$CHECK_MAIN" --no-progress-bar
}

@test "a stale symlink produces a matching rm line in the fix script" {
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/broken-link-target"
  ln -s "/nonexistent/for-testing" "$FIXTURE/home/.config/testkit/broken-link-target"

  run_check
  [ "$status" -ne 0 ]
  [ -f "$FIX_SCRIPT" ]
  grep -qF "rm -- '$FIXTURE/home/.config/testkit/broken-link-target'" "$FIX_SCRIPT"
  [[ "$output" == *"Fix script for the above: ${FIX_SCRIPT}"* ]]
}

@test "the fix script actually removes the symlink when run" {
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/broken-link-target"
  ln -s "/nonexistent/for-testing" "$FIXTURE/home/.config/testkit/broken-link-target"

  run_check
  [ -L "$FIXTURE/home/.config/testkit/broken-link-target" ]
  sh "$FIX_SCRIPT"
  [ ! -e "$FIXTURE/home/.config/testkit/broken-link-target" ]
  [ ! -L "$FIXTURE/home/.config/testkit/broken-link-target" ]
}

@test "a real file blocking a Kit target is commented as MANUAL, not auto-removed" {
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/blocked-file-target"
  : > "$FIXTURE/home/.config/testkit/blocked-file-target"

  run_check
  [ "$status" -ne 0 ]
  grep -qF "#  MANUAL: $FIXTURE/home/.config/testkit/blocked-file-target" "$FIX_SCRIPT"
  ! grep -qF "rm -- '$FIXTURE/home/.config/testkit/blocked-file-target'" "$FIX_SCRIPT"
  [ -e "$FIXTURE/home/.config/testkit/blocked-file-target" ]
}

@test "no fix script is left behind when nothing needs fixing" {
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/fine"
  ln -s "$FIXTURE/kits/testkit/stow/dot-config/testkit/fine" "$FIXTURE/home/.config/testkit/fine"

  run_check
  [ "$status" -eq 0 ]
  [ ! -e "$FIX_SCRIPT" ]
  [[ "$output" != *"Fix script for the above"* ]]
}

@test "a stale fix script from a previous run is removed when this run finds nothing wrong" {
  mkdir -p "$(dirname "$FIX_SCRIPT")"
  echo "rm -- '/some/stale/leftover'" > "$FIX_SCRIPT"

  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/fine"
  ln -s "$FIXTURE/kits/testkit/stow/dot-config/testkit/fine" "$FIXTURE/home/.config/testkit/fine"

  run_check
  [ "$status" -eq 0 ]
  [ ! -e "$FIX_SCRIPT" ]
}
