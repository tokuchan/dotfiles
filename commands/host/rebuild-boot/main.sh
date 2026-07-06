#!/bin/sh
set -eu
host="$(hostname)"
sudo nixos-rebuild boot --flake "git+file://${RUN_ROOT}?dir=nix#${host}"
