Run this repo's own regression test suite (bats, tests/) -- not run.sh's own engine tests (those live in the vendored .run/ submodule).

Environment-independent by design: syntax-checks every mutating command instead of running it for real, and only executes read-only commands or isolated flake-eval checks. See docs/adr/0011.
