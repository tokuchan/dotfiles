#!/bin/sh
set -eu
file="${1:?usage: dotfiles host edit <configuration|home|kits|hardware-configuration>}"
host="$(hostname)"
target="${RUN_ROOT}/hosts/${host}/nix/${file}.nix"

if [ ! -f "$target" ]; then
  echo "No such file: $target" >&2
  exit 1
fi

exec "${EDITOR:-vi}" "$target"
