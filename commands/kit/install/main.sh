#!/bin/sh
set -eu
name="${1:?usage: dotfiles kit install <name>}"
host="$(hostname)"
kits_file="${RUN_ROOT}/hosts/${host}/nix/kits.nix"

if [ ! -f "$kits_file" ]; then
  echo "No kits.nix for host '${host}' (${kits_file})" >&2
  echo "Is this host registered? See: dotfiles host new" >&2
  exit 1
fi

# kits.nix is machine-managed and always written with enabledKits/
# excludedKits as single-line `key = [ "a" "b" ];` lists -- see
# CONTEXT.md ("Kit State File"). This assumes that shape.
awk -v name="$name" '
  /excludedKits[[:space:]]*=/ { gsub("\"" name "\"[[:space:]]*", "") }
  /enabledKits[[:space:]]*=/ && index($0, "\"" name "\"") == 0 {
    sub(/\[/, "[ \"" name "\"")
  }
  { print }
' "$kits_file" > "${kits_file}.tmp"
mv "${kits_file}.tmp" "$kits_file"

echo "Enabled '${name}' on ${host}. Rebuilding..."
"${RUN_ROOT}/dotfiles" host rebuild-switch

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  stow -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  echo "Stowed kits/${name}/stow -> \$HOME"
fi
