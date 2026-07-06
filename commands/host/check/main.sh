#!/bin/sh
set -eu
nix flake check "git+file://${RUN_ROOT}?dir=nix"
