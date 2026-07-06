#!/bin/sh
set -eu
host="$(hostname)"
sudo nixos-rebuild switch --flake "git+file://${RUN_ROOT}?dir=nix#${host}"
