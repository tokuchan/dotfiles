#!/bin/sh
set -eu
host="$(hostname)"
sudo nixos-rebuild test --flake "git+file://${RUN_ROOT}?dir=nix#${host}"
