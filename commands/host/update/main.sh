#!/bin/sh
set -eu
# Run from nix/ directly (not the git+file wrapper) so flake.lock is
# written back to the real file, not a copied store source.
cd "${RUN_ROOT}/nix"
nix flake update
