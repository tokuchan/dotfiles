#!/bin/sh
set -eu
host="$(hostname)"
nix build "git+file://${RUN_ROOT}?dir=nix#nixosConfigurations.${host}.config.system.build.toplevel"
