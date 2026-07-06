#!/bin/sh
set -eu
host="$("${RUN_ROOT}/dotfiles" host name)"
flake="git+file://${RUN_ROOT}?dir=nix#${host}"

if [ -f "${RUN_ROOT}/hosts/${host}/nix/configuration.nix" ]; then
  sudo nixos-rebuild test --flake "$flake"
elif [ -f "${RUN_ROOT}/hosts/${host}/nix/home.nix" ]; then
  # home-manager has no separate "activate without persisting a boot
  # generation" mode -- switch is the closest equivalent.
  home-manager switch --flake "$flake"
else
  echo "hosts/${host} has no home.nix or configuration.nix -- nothing to rebuild." >&2
  echo "Use 'dotfiles kit install <name>' instead." >&2
  exit 1
fi
