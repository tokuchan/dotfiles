#!/bin/sh
set -eu
nix flake check "git+file://${RUN_ROOT}?dir=nix"

host="$("${RUN_ROOT}/dotfiles" host name)"
host_nix_dir="${RUN_ROOT}/hosts/${host}/nix"
kits_dir="${RUN_ROOT}/kits"

if [ ! -f "${host_nix_dir}/configuration.nix" ] && [ ! -f "${host_nix_dir}/home.nix" ]; then
  # Flakes/Legacy-Nix/Locked-down Host: install is already imperative and
  # immediate, so there's no declared-vs-activated drift to catch.
  exit 0
fi

# Activation-drift check: a Kit can be "installed" per kits.nix/Default
# Kits List but not yet active on this machine if home-manager/
# nixos-rebuild switch hasn't actually been run since the config
# changed. `nix flake check` only evaluates/builds -- it has no
# visibility into live activation state, so this is a genuinely
# separate check.
#
# Opt-in only: a Kit is checked only if kits/<name>/command exists
# (its content is the command expected on PATH), OR it's a
# simple-kits.nix entry (kit name == nixpkgs attribute is already the
# convention there, so it defaults to checking the kit name itself
# unless overridden). Most directory-based Kits are config-only or
# provide many commands, not one matching their own name -- they're
# silently skipped unless they opt in with a command file.
# Flattens newlines first so this works whether the list is on one
# line (machine-written hosts/<host>/nix/kits.nix) or one entry per
# line (hand-formatted kits/default-kits.nix, kits/simple-kits.nix) --
# `grep -o` never matches across a real newline on its own.
extract_list() {
  tr '\n' ' ' < "$1" 2>/dev/null | grep -o "$2[[:space:]]*=[[:space:]]*\[[^]]*\]" | grep -o '"[^"]*"' | tr -d '"'
}

default_names="$(extract_list "${kits_dir}/default-kits.nix" defaultKits)"
enabled_names="$(extract_list "${host_nix_dir}/kits.nix" enabledKits)"
excluded_names="$(extract_list "${host_nix_dir}/kits.nix" excludedKits)"
simple_names="$(extract_list "${kits_dir}/simple-kits.nix" names)"
effective="$(printf '%s\n%s\n' "$default_names" "$enabled_names" | grep -v '^$' | sort -u | awk -v excl="$excluded_names" '
  BEGIN { n = split(excl, arr, "\n"); for (i = 1; i <= n; i++) if (arr[i] != "") ex[arr[i]] = 1 }
  !($0 in ex)
')"

problems=0
# `for ... in $effective` (unquoted, word-split on newline) rather than
# piping into `while read` -- a pipe's right-hand side runs in a
# subshell in POSIX sh, so `problems=1` set inside one wouldn't survive
# past the loop.
for name in $effective; do
  cmd=""
  if [ -f "${kits_dir}/${name}/command" ]; then
    cmd="$(head -n1 "${kits_dir}/${name}/command")"
  elif printf '%s\n' "$simple_names" | grep -qFx "$name"; then
    cmd="$name"
  fi

  [ -n "$cmd" ] || continue

  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "WARNING: Kit '${name}' is installed but '${cmd}' isn't on PATH -- activate with 'dotfiles host rebuild-switch'?" >&2
    problems=1
  fi
done

exit "$problems"
