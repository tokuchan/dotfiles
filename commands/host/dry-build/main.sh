#!/bin/sh
set -eu
host="$(hostname)"
sudo nixos-rebuild dry-build --flake "git+file://${RUN_ROOT}?dir=nix#${host}"
