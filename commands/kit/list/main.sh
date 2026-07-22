#!/bin/sh
set -eu

host="$("${RUN_ROOT}/dotfiles" host name)"
host_nix_dir="${RUN_ROOT}/hosts/${host}/nix"
kits_dir="${RUN_ROOT}/kits"

# Extract a Nix list's quoted string elements for a given key. Flattens
# newlines first so this works whether the list is on one line (like
# the machine-written hosts/<host>/nix/kits.nix) or one entry per line
# (like the hand-formatted kits/default-kits.nix and
# kits/simple-kits.nix) -- `grep -o` never matches across a real
# newline on its own.
extract_list() {
  tr '\n' ' ' < "$1" 2>/dev/null | grep -o "$2[[:space:]]*=[[:space:]]*\[[^]]*\]" | grep -o '"[^"]*"' | tr -d '"'
}

# Every available Kit: directories under kits/ (custom Kits with
# nix/, stow/, and/or container/) plus names in kits/simple-kits.nix
# (nixpkgs-only Kits with no directory at all).
dir_names="$(find "$kits_dir" -mindepth 1 -maxdepth 1 -type d -exec basename {} \;)"
simple_names="$(extract_list "${kits_dir}/simple-kits.nix" names)"
all_names="$(printf '%s\n%s\n' "$dir_names" "$simple_names" | grep -v '^$' | sort -u)"

printf 'name\tstatus\n'

if [ -f "${host_nix_dir}/configuration.nix" ] || [ -f "${host_nix_dir}/home.nix" ]; then
  # NixOS/Home-Manager Host: status is the declared effective set,
  # (Default Kits List ++ enabledKits) - excludedKits -- see
  # CONTEXT.md ("Kit State File").
  default_names="$(extract_list "${kits_dir}/default-kits.nix" defaultKits)"
  enabled_names="$(extract_list "${host_nix_dir}/kits.nix" enabledKits)"
  excluded_names="$(extract_list "${host_nix_dir}/kits.nix" excludedKits)"
  effective="$(printf '%s\n%s\n' "$default_names" "$enabled_names" | grep -v '^$' | sort -u | awk -v excl="$excluded_names" '
    BEGIN { n = split(excl, arr, "\n"); for (i = 1; i <= n; i++) if (arr[i] != "") ex[arr[i]] = 1 }
    !($0 in ex)
  ')"

  printf '%s\n' "$all_names" | while IFS= read -r name; do
    if printf '%s\n' "$effective" | grep -qFx "$name"; then
      printf '%s\tinstalled\n' "$name"
    else
      printf '%s\tnot-installed\n' "$name"
    fi
  done
else
  # Flakes/Legacy-Nix/Locked-down Host: no kits.nix evaluation exists,
  # so check what's actually present on the machine, live -- same
  # detection order as commands/kit/install/main.sh.
  if command -v nix >/dev/null 2>&1 && nix show-config 2>/dev/null | grep -q '^experimental-features.*flakes'; then
    installed="$(nix profile list 2>/dev/null | grep '^Flake attribute:' | sed 's/.*\.//')"
  elif command -v nix >/dev/null 2>&1; then
    installed="$(nix-env -q 2>/dev/null)"
  else
    installed=""
  fi

  printf '%s\n' "$all_names" | while IFS= read -r name; do
    if printf '%s\n' "$installed" | grep -qE "^${name}(-[0-9].*)?\$"; then
      printf '%s\tinstalled\n' "$name"
    elif [ -f "${RUN_ROOT}/commands/${name}/main.sh" ] && [ -d "${kits_dir}/${name}/container" ]; then
      printf '%s\tinstalled\n' "$name"
    else
      printf '%s\tnot-installed\n' "$name"
    fi
  done
fi
