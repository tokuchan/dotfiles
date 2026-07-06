#!/bin/sh
set -eu
host="$("${RUN_ROOT}/dotfiles" host name)"
flake="git+file://${RUN_ROOT}?dir=nix"

if [ -f "${RUN_ROOT}/hosts/${host}/nix/configuration.nix" ]; then
  nix build "${flake}#nixosConfigurations.${host}.config.system.build.toplevel"
elif [ -f "${RUN_ROOT}/hosts/${host}/nix/home.nix" ]; then
  nix build "${flake}#homeConfigurations.${host}.activationPackage"
else
  echo "hosts/${host} has no home.nix or configuration.nix -- nothing to rebuild." >&2
  echo "Use 'dotfiles kit install <name>' instead." >&2
  exit 1
fi
