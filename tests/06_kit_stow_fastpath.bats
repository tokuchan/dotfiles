#!/usr/bin/env bats
# Regression tests for kit install/remove's Host Stow Fast Path
# (docs/adr/0012): skip run.sh's container and call the host's own
# `stow` directly when it's already >= 2.4.1. Uses a fake `stow` on
# PATH with a controlled --version output, so this is deterministic
# regardless of what's actually installed on whatever machine runs the
# suite -- and a fake `dotfiles` (kit install/remove call the real one
# by absolute path, same reason tests/05 needs a fixture RUN_ROOT) that
# logs whenever the container-dispatched stow path is taken, so the
# fast path and the fallback can each be verified directly rather than
# inferred from exit codes alone.

REPO_ROOT="$BATS_TEST_DIRNAME/.."
INSTALL_MAIN="$REPO_ROOT/commands/kit/install/main.sh"
REMOVE_MAIN="$REPO_ROOT/commands/kit/remove/main.sh"

setup() {
  FIXTURE="$(mktemp -d)"
  mkdir -p "$FIXTURE/hosts/testhost/nix"
  mkdir -p "$FIXTURE/kits/testkit/stow/dot-config/testkit"
  mkdir -p "$FIXTURE/bin"
  # Both fake stows here only ever log an invocation, never touch a real
  # $HOME -- but override it anyway (see tests/05's setup for why: a
  # stray symlink actually landed in the real ~/.config once, from a
  # test that assumed a fake stow was always in play).
  mkdir -p "$FIXTURE/home"
  : > "$FIXTURE/hosts/testhost/nix/configuration.nix"
  : > "$FIXTURE/kits/testkit/stow/dot-config/testkit/config"
  cat > "$FIXTURE/kits/simple-kits.nix" <<'EOF'
{ names = [ ]; }
EOF
  cat > "$FIXTURE/hosts/testhost/nix/kits.nix" <<'EOF'
{
  enabledKits = [ ];
  excludedKits = [ ];
}
EOF

  # $FIXTURE bakes in now (unquoted heredoc delimiter); $* stays literal
  # for the script to evaluate at its own runtime.
  cat > "$FIXTURE/dotfiles" <<EOF
#!/bin/sh
case "\$*" in
  "host name") echo "testhost" ;;
  "host rebuild-switch") exit 0 ;;
  *stow*)
    echo "CONTAINER_STOW_INVOKED \$*" >> "${FIXTURE}/container.log"
    exit 0
    ;;
  *) exit 0 ;;
esac
EOF
  chmod +x "$FIXTURE/dotfiles"
}

teardown() {
  rm -rf "$FIXTURE"
}

# $1 = version string stow --version should report
fake_host_stow() {
  version="$1"
  cat > "$FIXTURE/bin/stow" <<EOF
#!/bin/sh
if [ "\$1" = "--version" ]; then
  echo "stow (GNU Stow) version ${version}"
  exit 0
fi
echo "HOST_STOW_INVOKED \$*" >> "${FIXTURE}/host-stow.log"
exit 0
EOF
  chmod +x "$FIXTURE/bin/stow"
}

@test "kit install: uses the host's stow directly when it's >= 2.4.1" {
  fake_host_stow "2.4.1"
  run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -eq 0 ]
  [ -s "$FIXTURE/host-stow.log" ]
  [ ! -s "$FIXTURE/container.log" ]
  [[ "$output" == *"skipping run.sh's container"* ]]
}

@test "kit install: uses the host's stow directly when it's newer than 2.4.1 (numeric, not lexicographic, comparison)" {
  fake_host_stow "2.10.0"
  run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -eq 0 ]
  [ -s "$FIXTURE/host-stow.log" ]
  [ ! -s "$FIXTURE/container.log" ]
}

@test "kit install: falls back to the container when host stow is too old" {
  fake_host_stow "2.3.1"
  run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -eq 0 ]
  [ ! -f "$FIXTURE/host-stow.log" ]
  [ -s "$FIXTURE/container.log" ]
  [[ "$output" == *"via containerized run.sh"* ]]
}

@test "kit install: falls back to the container when no stow is on PATH at all" {
  # Deliberately no fake stow binary. Rather than trust that whatever
  # machine runs this suite happens to have no *other* stow reachable
  # somewhere on its ambient PATH, build a fully isolated PATH out of
  # symlinks to just the coreutils this script actually needs --
  # deterministic regardless of host layout.
  mkdir -p "$FIXTURE/isolated-bin"
  for tool in sh env awk grep cp mktemp mv basename head tr sed mkdir rm; do
    resolved="$(command -v "$tool")"
    ln -s "$resolved" "$FIXTURE/isolated-bin/$tool"
  done
  run env PATH="$FIXTURE/bin:$FIXTURE/isolated-bin" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$INSTALL_MAIN" testkit
  [ "$status" -eq 0 ]
  [ -s "$FIXTURE/container.log" ]
}

@test "kit remove: uses the host's stow directly when it's >= 2.4.1" {
  cat > "$FIXTURE/hosts/testhost/nix/kits.nix" <<'EOF'
{
  enabledKits = [ "testkit" ];
  excludedKits = [ ];
}
EOF
  fake_host_stow "2.4.1"
  run env PATH="$FIXTURE/bin:$PATH" RUN_ROOT="$FIXTURE" HOME="$FIXTURE/home" sh "$REMOVE_MAIN" testkit
  [ "$status" -eq 0 ]
  [ -s "$FIXTURE/host-stow.log" ]
  [ ! -s "$FIXTURE/container.log" ]
}
