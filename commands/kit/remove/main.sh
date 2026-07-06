#!/bin/sh
set -eu
name="${1:?usage: dotfiles kit remove <name>}"
host="$("${RUN_ROOT}/dotfiles" host name)"
host_nix_dir="${RUN_ROOT}/hosts/${host}/nix"
kits_file="${host_nix_dir}/kits.nix"

if [ ! -f "$kits_file" ]; then
  echo "No kits.nix for host '${host}' (${kits_file})" >&2
  exit 1
fi

# See commands/kit/install/main.sh for the single-line-list assumption
# and why kits.nix is updated unconditionally.
awk -v name="$name" '
  /enabledKits[[:space:]]*=/ { gsub("\"" name "\"[[:space:]]*", "") }
  /excludedKits[[:space:]]*=/ && index($0, "\"" name "\"") == 0 {
    sub(/\[/, "[ \"" name "\"")
  }
  { print }
' "$kits_file" > "${kits_file}.tmp"
mv "${kits_file}.tmp" "$kits_file"

if [ -f "${host_nix_dir}/configuration.nix" ] || [ -f "${host_nix_dir}/home.nix" ]; then
  echo "Disabled '${name}' on ${host}. Rebuilding..."
  "${RUN_ROOT}/dotfiles" host rebuild-switch
else
  # See commands/kit/install/main.sh for the tier detection this mirrors.
  if command -v nix >/dev/null 2>&1 && nix show-config 2>/dev/null | grep -q '^experimental-features.*flakes'; then
    echo "Removing '${name}' via nix profile (Flakes Host)..."
    # `nix profile remove` matches by flake attribute path, not by bare
    # name -- and exits 0 even on a no-match, so there's nothing to
    # usefully fall back from. legacyPackages.<system>.<name> is what
    # `nix profile install nixpkgs#<name>` actually records (verified
    # via `nix profile list`); system is hardcoded to x86_64-linux
    # elsewhere in this flake too.
    nix profile remove "legacyPackages.x86_64-linux.${name}"
  elif command -v nix >/dev/null 2>&1; then
    echo "Removing '${name}' via nix-env (Legacy-Nix Host)..."
    nix-env -e "${name}"
  elif [ -f "${RUN_ROOT}/commands/${name}/main.sh" ]; then
    echo "Removing '${name}' as a container-dispatched command (Locked-down Host)..."
    rm -rf "${RUN_ROOT}/commands/${name}"
    if [ -f "${RUN_ROOT}/kits/${name}/container/pkg" ]; then
      "${RUN_ROOT}/dotfiles" --remove "$(cat "${RUN_ROOT}/kits/${name}/container/pkg")" || true
    fi
  else
    echo "Nothing to remove for '${name}' on this host (no nix, no installed container command)." >&2
  fi
fi

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  stow -D -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  echo "Unstowed kits/${name}/stow from \$HOME"
fi
