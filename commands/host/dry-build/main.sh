#!/bin/sh
set -eu
host="$("${RUN_ROOT}/dotfiles" host name)"
flake="git+file://${RUN_ROOT}?dir=nix"

if [ -f "${RUN_ROOT}/hosts/${host}/nix/configuration.nix" ]; then
  sudo nixos-rebuild dry-build --flake "${flake}#${host}"
elif [ -f "${RUN_ROOT}/hosts/${host}/nix/home.nix" ]; then
  # home-manager has no distinct dry-build verb; building the
  # activation package without running it is the equivalent.
  nix build "${flake}#homeConfigurations.${host}.activationPackage"
else
  echo "hosts/${host} has no home.nix or configuration.nix -- nothing to rebuild." >&2
  echo "Use 'dotfiles kit install <name>' instead." >&2
  exit 1
fi
