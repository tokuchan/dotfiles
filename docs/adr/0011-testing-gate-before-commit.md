# A regression test suite gates every commit, scoped to what can actually be verified

`dotfiles host check` crashed outright (`nix flake check` refusing to evaluate `packages.x86_64-linux.westinghouse-whtp203e-cups-driver` -- an unfree package that the flake-level `pkgs` never got `allowUnfree` for) and nothing caught it before it shipped. No test suite existed, and nothing forced any `dotfiles` command to actually be run before a change was committed.

Decision: `tests/` (repo root, bats, run via `dotfiles test`) must pass before committing a change to `commands/`, `nix/`, `hosts/`, or `kits/`. A new or changed command needs a matching test.

The gate is scoped deliberately, not "every command exits 0" -- that's impossible to satisfy in general and would just get ignored:

- **Mutating commands are syntax-checked only, never executed for real.** `rebuild-*`, `gc`, `update`, `kit install/remove`, `stow`, `fmt` touch the live system, `$HOME`, or `flake.lock` -- a test suite that actually ran `nixos-rebuild switch` or `nix-env -e` on every run would be actively dangerous. `sh -n` on every `commands/**/main.sh` is the ceiling for these.
- **Only genuinely read-only commands are executed for real** (`host name`, `status`, `kit list`, `--list-commands`, `--help`) and must exit 0.
- **A code defect is not the same failure as a legitimately absent external resource.** `host dry-build`/`build`/`check` also evaluate `nixosConfigurations.Asgard`, which needs the `spacemacs` Kit's self-referential `dotfiles` flake input over SSH -- failing because a given machine has no SSH key for that is an environment fact, not a bug, and chasing it into the test suite would make the suite fail identically before and after any real fix. Where a specific flake output needs regression coverage (see `tests/03_flake_packages.bats` for this exact incident), target that output in isolation via `nix eval`, not the full `host check` invocation.

`tests/` lives at the repo root, not inside the vendored `.run/` submodule (that's `run.sh`'s own engine test suite, a separate repo) -- see CONTEXT.md, "Task Runner". `commands/test/main.sh` (`exec bats "$RUN_ROOT/tests/"`) is this project's own entry point, mirroring the vendored engine's identical pattern for its own tests.
