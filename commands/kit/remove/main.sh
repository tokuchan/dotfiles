#!/bin/sh
set -eu
name="${1:?usage: dotfiles kit remove <name>}"
host="$(hostname)"
kits_file="${RUN_ROOT}/hosts/${host}/nix/kits.nix"

if [ ! -f "$kits_file" ]; then
  echo "No kits.nix for host '${host}' (${kits_file})" >&2
  exit 1
fi

# See commands/kit/install/main.sh for the single-line-list assumption.
awk -v name="$name" '
  /enabledKits[[:space:]]*=/ { gsub("\"" name "\"[[:space:]]*", "") }
  /excludedKits[[:space:]]*=/ && index($0, "\"" name "\"") == 0 {
    sub(/\[/, "[ \"" name "\"")
  }
  { print }
' "$kits_file" > "${kits_file}.tmp"
mv "${kits_file}.tmp" "$kits_file"

echo "Disabled '${name}' on ${host}. Rebuilding..."
"${RUN_ROOT}/dotfiles" host rebuild-switch

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  stow -D -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  echo "Unstowed kits/${name}/stow from \$HOME"
fi
