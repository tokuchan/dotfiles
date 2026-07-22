#!/usr/bin/env bats
# Regression test: `dotfiles host check` (nix flake check) crashed outright
# with "Package ... has an unfree license ..., refusing to evaluate" while
# evaluating packages.x86_64-linux.westinghouse-whtp203e-cups-driver.
# nix/flake.nix's flake-level `pkgs` (used only for the `packages.${system}`
# output) was built without config.allowUnfree = true -- a NixOS Host's own
# `pkgs` gets that via configuration.nix (docs/adr/0007's blanket policy),
# but this is a separate `pkgs` instantiation that didn't inherit it.
#
# Targets the packages output directly (forcing drvPath, which is what
# actually triggers nixpkgs' unfree check) instead of running
# `dotfiles host check`/`nix flake check` in full: the full check also
# evaluates nixosConfigurations.Asgard, which needs the spacemacs Kit's
# self-referential `dotfiles` flake input over SSH -- an environment/network
# dependency, not a code defect, and out of scope here (see docs/adr/0011).
# That means this test can go red/green in any environment, including one
# with no SSH access at all.

REPO_ROOT="$BATS_TEST_DIRNAME/.."

@test "flake packages output evaluates without an unfree-license error" {
  run nix eval "git+file://${REPO_ROOT}?dir=nix#packages.x86_64-linux.westinghouse-whtp203e-cups-driver.drvPath"
  [ "$status" -eq 0 ]
  [[ "$output" != *"refusing to evaluate"* ]]
}
