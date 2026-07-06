#!/bin/sh
set -eu
host="$("${RUN_ROOT}/dotfiles" host name)"
flake="git+file://${RUN_ROOT}?dir=nix#${host}"

if [ -f "${RUN_ROOT}/hosts/${host}/nix/configuration.nix" ]; then
  sudo nixos-rebuild boot --flake "$flake"
elif [ -f "${RUN_ROOT}/hosts/${host}/nix/home.nix" ]; then
  echo "hosts/${host} is a Home-Manager Host -- there's no bootloader/generation concept to set for next boot." >&2
  echo "Use 'dotfiles host rebuild-switch' instead." >&2
  exit 1
else
  echo "hosts/${host} has no home.nix or configuration.nix -- nothing to rebuild." >&2
  echo "Use 'dotfiles kit install <name>' instead." >&2
  exit 1
fi
