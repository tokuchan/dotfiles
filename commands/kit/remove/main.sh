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

# See commands/kit/install/main.sh for why this snapshots kits.nix (a
# plain backup-and-restore, not a git-based revert) and why rollback
# stays armed only through the activation step, not the stow step
# after it.
kits_file_backup="$(mktemp)"
cp "$kits_file" "$kits_file_backup"

rollback_armed=1
cleanup() {
  if [ "$rollback_armed" = 1 ]; then
    cp "$kits_file_backup" "$kits_file"
    echo "Rolled back ${kits_file} -- '${name}' was not left disabled since deactivation didn't complete." >&2
  fi
  rm -f "${kits_file_backup:-}" 2>/dev/null || true
}
on_signal() {
  cleanup
  exit 1
}
trap cleanup EXIT
trap on_signal INT TERM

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
  echo "Disabled '${name}' in ${kits_file}." >&2
  echo "==> Rebuilding ${host}'s full NixOS/home-manager configuration now (a whole-system rebuild, not just this one Kit -- can take several minutes)..." >&2
  "${RUN_ROOT}/dotfiles" host rebuild-switch
  rollback_armed=0
else
  # See commands/kit/install/main.sh for the tier detection and the
  # nixpkgs_attr gating this mirrors -- only remove via nix profile/
  # nix-env when we know the Kit actually has a known nixpkgs
  # attribute (simple-kits.nix entry, or an explicit
  # kits/<name>/nixpkgs-attribute opt-in).
  nixpkgs_attr=""
  if tr '\n' ' ' < "${RUN_ROOT}/kits/simple-kits.nix" 2>/dev/null | grep -o 'names[[:space:]]*=[[:space:]]*\[[^]]*\]' | grep -o '"[^"]*"' | tr -d '"' | grep -qFx "$name"; then
    nixpkgs_attr="$name"
  elif [ -f "${RUN_ROOT}/kits/${name}/nixpkgs-attribute" ]; then
    nixpkgs_attr="$(head -n1 "${RUN_ROOT}/kits/${name}/nixpkgs-attribute")"
  fi

  if [ -n "$nixpkgs_attr" ] && command -v nix >/dev/null 2>&1 && nix show-config 2>/dev/null | grep -q '^experimental-features.*flakes'; then
    echo "Removing '${name}' via nix profile (Flakes Host)..."
    # `nix profile remove` matches by flake attribute path, not by bare
    # name -- and exits 0 even on a no-match, so there's nothing to
    # usefully fall back from. legacyPackages.<system>.<attr> is what
    # `nix profile install nixpkgs#<attr>` actually records (verified
    # via `nix profile list`); system is hardcoded to x86_64-linux
    # elsewhere in this flake too.
    nix profile remove "legacyPackages.x86_64-linux.${nixpkgs_attr}"
  elif [ -n "$nixpkgs_attr" ] && command -v nix >/dev/null 2>&1; then
    echo "Removing '${name}' via nix-env (Legacy-Nix Host)..."
    nix-env -e "${nixpkgs_attr}"
  elif [ -f "${RUN_ROOT}/commands/${name}/main.sh" ]; then
    echo "Removing '${name}' as a container-dispatched command (Locked-down Host)..."
    rm -rf "${RUN_ROOT}/commands/${name}"
    if [ -f "${RUN_ROOT}/kits/${name}/container/pkg" ]; then
      "${RUN_ROOT}/dotfiles" --remove "$(cat "${RUN_ROOT}/kits/${name}/container/pkg")" || true
    fi
  else
    echo "Nothing to remove for '${name}' on this host (no known nixpkgs attribute installed, no container command)." >&2
  fi
  rollback_armed=0
fi

kit_stow_dir="${RUN_ROOT}/kits/${name}/stow"
if [ -d "$kit_stow_dir" ]; then
  # See commands/kit/install/main.sh for why this goes through
  # `dotfiles stow` (containerized, pinned stow version) instead of
  # bare stow, why --mirror is required, why no "--" before -D, and
  # why the host's own stow is preferred when it's already new enough
  # (docs/adr/0012).
  use_host_stow=0
  if command -v stow >/dev/null 2>&1; then
    host_stow_version="$(stow --version 2>/dev/null | grep -o '[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*' | head -n1)"
    if [ -n "$host_stow_version" ]; then
      host_stow_num="$(printf '%s' "$host_stow_version" | awk -F. '{ printf "%02d%02d%02d", $1, $2, $3 }')"
      [ "$host_stow_num" -ge 020401 ] && use_host_stow=1
    fi
  fi

  if [ "$use_host_stow" = 1 ]; then
    echo "==> Unstowing kits/${name}/stow from \$HOME (host stow ${host_stow_version} is new enough -- skipping run.sh's container)..." >&2
    stow -D -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  else
    echo "==> Unstowing kits/${name}/stow from \$HOME (via containerized run.sh -- may need to build or pull its toolchain image the first time)..." >&2
    "${RUN_ROOT}/dotfiles" --mirror "${HOME}" stow -D -d "${RUN_ROOT}/kits/${name}" -t "${HOME}" --dotfiles stow
  fi
  echo "Unstowed kits/${name}/stow from \$HOME"
fi
