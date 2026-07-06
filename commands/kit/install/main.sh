#!/bin/sh
set -eu
name="${1:?usage: dotfiles kit install <name>}"
host="$("${RUN_ROOT}/dotfiles" host name)"
host_nix_dir="${RUN_ROOT}/hosts/${host}/nix"
kits_file="${host_nix_dir}/kits.nix"

if [ ! -f "$kits_file" ]; then
  echo "No kits.nix for host '${host}' (${kits_file})" >&2
  echo "Is this host registered? See: dotfiles host new" >&2
  exit 1
fi

# kits.nix is machine-managed and always written with enabledKits/
# excludedKits as single-line `key = [ "a" "b" ];` lists -- see
# CONTEXT.md ("Kit State File"). This assumes that shape. Updated
# unconditionally, even on the tiers below where nothing evaluates it
# via Nix -- it's still the record of what's been installed.
awk -v name="$name" '
  /excludedKits[[:space:]]*=/ { gsub("\"" name "\"[[:space:]]*", "") }
  /enabledKits[[:space:]]*=/ && index($0, "\"" name "\"") == 0 {
    sub(/\[/, "[ \"" name "\"")
  }
  { print }
' "$kits_file" > "${kits_file}.tmp"
mv "${kits_file}.tmp" "$kits_file"

if [ -f "${host_nix_dir}/configuration.nix" ] || [ -f "${host_nix_dir}/home.nix" ]; then
  # NixOS Host or Home-Manager Host: declarative, rebuild picks it up.
  echo "Enabled '${name}' on ${host}. Rebuilding..."
  "${RUN_ROOT}/dotfiles" host rebuild-switch
else
  # Flakes / Legacy-Nix / Locked-down Host: no flake output at all --
  # live-detect what's actually available on this machine, every time.
  # See CONTEXT.md ("Host Kind") and docs/adr/0005-0006.
  if command -v nix >/dev/null 2>&1 && nix show-config 2>/dev/null | grep -q '^experimental-features.*flakes'; then
    echo "Installing '${name}' via nix profile (Flakes Host)..."
    nix profile install "nixpkgs#${name}"
  elif command -v nix >/dev/null 2>&1; then
    echo "Installing '${name}' via nix-env (Legacy-Nix Host)..."
    nix-env -iA "nixpkgs.${name}"
  elif [ -d "${RUN_ROOT}/kits/${name}/container" ]; then
    echo "Installing '${name}' via Kit Container (Locked-down Host)..."
    mkdir -p "${RUN_ROOT}/commands/${name}"
    cp "${RUN_ROOT}/kits/${name}/container/main.sh" "${RUN_ROOT}/commands/${name}/main.sh"
    chmod +x "${RUN_ROOT}/commands/${name}/main.sh"
    if [ -f "${RUN_ROOT}/kits/${name}/container/pkg" ]; then
      "${RUN_ROOT}/dotfiles" --add "$(cat "${RUN_ROOT}/kits/${name}/container/pkg")"
    fi
    echo "Installed 'dotfiles ${name}' as a container-dispatched command."
  else
    echo "Kit '${name}' has no container/ delivery and this host has no usable Nix -- can't install it here." >&2
    exit 1
  fi
fi

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  stow -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  echo "Stowed kits/${name}/stow -> \$HOME"
fi
