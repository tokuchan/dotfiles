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
  #
  # Only attempt nix profile/nix-env when we KNOW the right nixpkgs
  # attribute: a kits/simple-kits.nix entry (name == attribute is the
  # convention there), or a directory-based Kit that explicitly opts in
  # via kits/<name>/nixpkgs-attribute. Never guess from the Kit's own
  # name otherwise -- a Kit's home-manager packaging can be completely
  # unrelated to a plain nixpkgs attribute (jujitsu installs
  # unstable.jujutsu, not nixpkgs#jujitsu) or not exist at all (claude
  # is config-only), and guessing risks either a confusing nixpkgs
  # error or silently installing the wrong thing under a
  # coincidentally-matching name.
  nixpkgs_attr=""
  if tr '\n' ' ' < "${RUN_ROOT}/kits/simple-kits.nix" 2>/dev/null | grep -o 'names[[:space:]]*=[[:space:]]*\[[^]]*\]' | grep -o '"[^"]*"' | tr -d '"' | grep -qFx "$name"; then
    nixpkgs_attr="$name"
  elif [ -f "${RUN_ROOT}/kits/${name}/nixpkgs-attribute" ]; then
    nixpkgs_attr="$(head -n1 "${RUN_ROOT}/kits/${name}/nixpkgs-attribute")"
  fi

  if [ -n "$nixpkgs_attr" ] && command -v nix >/dev/null 2>&1 && nix show-config 2>/dev/null | grep -q '^experimental-features.*flakes'; then
    echo "Installing '${name}' via nix profile (Flakes Host)..."
    nix profile install "nixpkgs#${nixpkgs_attr}"
  elif [ -n "$nixpkgs_attr" ] && command -v nix >/dev/null 2>&1; then
    echo "Installing '${name}' via nix-env (Legacy-Nix Host)..."
    nix-env -iA "nixpkgs.${nixpkgs_attr}"
  elif [ -d "${RUN_ROOT}/kits/${name}/container" ]; then
    echo "Installing '${name}' via Kit Container (Locked-down Host)..."
    mkdir -p "${RUN_ROOT}/commands/${name}"
    cp "${RUN_ROOT}/kits/${name}/container/main.sh" "${RUN_ROOT}/commands/${name}/main.sh"
    chmod +x "${RUN_ROOT}/commands/${name}/main.sh"
    if [ -f "${RUN_ROOT}/kits/${name}/container/pkg" ]; then
      "${RUN_ROOT}/dotfiles" --add "$(cat "${RUN_ROOT}/kits/${name}/container/pkg")"
    fi
    echo "Installed 'dotfiles ${name}' as a container-dispatched command."
  elif [ -n "$nixpkgs_attr" ]; then
    echo "Kit '${name}' has no container/ delivery and this host has no usable Nix -- can't install it here." >&2
    exit 1
  else
    echo "Kit '${name}' has no known nixpkgs attribute (not a simple-kits.nix entry, no kits/${name}/nixpkgs-attribute) and no container/ delivery -- only stowing its dotfiles, if any." >&2
  fi
fi

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  # `dotfiles stow` (commands/stow/) runs GNU Stow inside run.sh's own
  # container, pinned to a known-good version -- the stow that ships
  # with Ubuntu/Debian (2.3.1 as of this writing) has a real bug in
  # --dotfiles mode when unfolding into a pre-existing, already-
  # populated target directory (e.g. ~/.claude with real session data
  # already in it): it crashes with "stow_contents() called with
  # non-directory path" instead of merging in. Confirmed fixed in
  # 2.4.1 via a minimal repro. --mirror "$HOME" is required since stow
  # writes outside the project directory, which the container doesn't
  # auto-mount. No "--" before -d: run.sh already inserts its own
  # separator before forwarding args to main.sh, and a second one here
  # would make stow treat -d/-t/--dotfiles as literal package names.
  "${RUN_ROOT}/dotfiles" --mirror "${HOME}" stow -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  echo "Stowed kits/${name}/stow -> \$HOME"
fi
