#!/bin/sh
set -eu

# Progress reporting -- three phases below (nix flake check, the stale-
# symlink sweep, the activation-drift check) can each take a real while
# with zero feedback otherwise. --progress-bar/--no-progress-bar override
# the default of "on if stderr is a terminal, off otherwise" -- so a
# script driving this command from a pipe/log file gets clean,
# unadorned output identical to before this feature existed, without
# having to guess our tty-detection.
progress=auto
for arg in "$@"; do
  case "$arg" in
    --progress-bar) progress=on ;;
    --no-progress-bar) progress=off ;;
    *)
      echo "usage: dotfiles host check [--progress-bar|--no-progress-bar]" >&2
      exit 1
      ;;
  esac
done
if [ "$progress" = auto ]; then
  if [ -t 2 ]; then progress=on; else progress=off; fi
fi

# Real progress bar (known total, e.g. "checking the Nth of N Kits"),
# used by the two phases below that loop over a known list of Kits.
# nix flake check itself has no discrete steps to count and already
# shows its own live status when stderr is a real terminal, so it just
# gets an announcing header line, not a bar -- wrapping/capturing its
# output here would lose that native progress instead of adding to it.
draw_progress() {
  # $1 = current, $2 = total, $3 = label
  [ "$progress" = on ] || return 0
  width=30
  filled=$(( $1 * width / $2 ))
  bar=""
  i=0
  while [ "$i" -lt "$filled" ]; do bar="${bar}#"; i=$((i + 1)); done
  while [ "$i" -lt "$width" ]; do bar="${bar}-"; i=$((i + 1)); done
  printf '\r\033[K[%s] %3d%% (%d/%d) %s' "$bar" "$(($1 * 100 / $2))" "$1" "$2" "$3" >&2
}

clear_progress() {
  [ "$progress" = on ] || return 0
  printf '\r\033[K' >&2
}

progress_header() {
  [ "$progress" = on ] || return 0
  echo "$1" >&2
}

progress_header "==> [1/3] Running nix flake check..."
nix flake check "git+file://${RUN_ROOT}?dir=nix"

kits_dir="${RUN_ROOT}/kits"
problems_file="$(mktemp)"
trap 'rm -f "$problems_file"' EXIT

# Stale-symlink / blocked-target check: applies to every Host Kind,
# since Kit Stow applies regardless of how (or whether) a Kit's
# package is installed. Catches leftovers from before a restructuring
# moved a Kit's dotfiles to a new path (e.g.
# stow/claude/.claude/commands -> kits/claude/stow/dot-claude/commands)
# -- a dangling symlink to the old location, or the presence of a
# freshly-placed real file it wasn't tracking, breaks GNU Stow's
# --dotfiles unfolding (see commands/kit/install/main.sh) even though
# `dotfiles kit install` never touched it.
progress_header "==> [2/3] Checking Kit stow trees for stale symlinks..."
set -- "${kits_dir}"/*/
total_kits=$#
kit_i=0
for kit_dir in "$@"; do
  kit_i=$((kit_i + 1))
  name="$(basename "$kit_dir")"
  draw_progress "$kit_i" "$total_kits" "$name"
  kit_stow_dir="${kit_dir}stow"
  [ -d "$kit_stow_dir" ] || continue

  # Plain newline-delimited find|read, not -print0/-d '' -- the latter
  # is a bash/ksh extension, not POSIX; /bin/sh is dash on Ubuntu/
  # Debian and doesn't support -d. Filenames can't contain a literal
  # newline on any POSIX filesystem, so plain `read -r` is sufficient
  # (this isn't the classic "spaces break word-splitting" problem --
  # IFS= and -r already handle spaces fine without -print0 at all).
  find "$kit_stow_dir" -type f 2>/dev/null | while IFS= read -r src; do
    rel="${src#"$kit_stow_dir"/}"
    # Translate dot- prefix per path component, same as GNU Stow's
    # --dotfiles: dot-config/foo -> .config/foo.
    target_rel="$(printf '%s' "$rel" | sed 's#\(^\|/\)dot-#\1.#g')"
    target="${HOME}/${target_rel}"

    if [ -L "$target" ] && [ ! -e "$target" ]; then
      link_dest="$(readlink "$target")"
      case "$link_dest" in
        *"/stow/"*)
          echo "WARNING: ${target} is a stale symlink to a pre-migration path (${link_dest}) -- remove it, then 'dotfiles kit install ${name}' can stow the current one" >&2
          ;;
        *)
          echo "WARNING: ${target} is a broken symlink -> ${link_dest}" >&2
          ;;
      esac
      echo x >> "$problems_file"
    elif [ -e "$target" ] && [ ! -L "$target" ]; then
      echo "WARNING: ${target} already exists as a real file, not a symlink (Kit '${name}') -- stow will refuse to link over it until it's moved or removed" >&2
      echo x >> "$problems_file"
    fi
  done
done
clear_progress

host="$("${RUN_ROOT}/dotfiles" host name)"
host_nix_dir="${RUN_ROOT}/hosts/${host}/nix"

if [ -f "${host_nix_dir}/configuration.nix" ] || [ -f "${host_nix_dir}/home.nix" ]; then
  # Activation-drift check: a Kit can be "installed" per kits.nix/
  # Default Kits List but not yet active on this machine if home-
  # manager/nixos-rebuild switch hasn't actually been run since the
  # config changed. `nix flake check` only evaluates/builds -- it has
  # no visibility into live activation state, so this is a genuinely
  # separate check.
  #
  # Opt-in only: a Kit is checked only if kits/<name>/command exists
  # (its content is the command expected on PATH), OR it's a
  # simple-kits.nix entry (kit name == nixpkgs attribute is already
  # the convention there, so it defaults to checking the kit name
  # itself unless overridden). Most directory-based Kits are
  # config-only or provide many commands, not one matching their own
  # name -- they're silently skipped unless they opt in with a
  # command file.
  #
  # Flattens newlines first so this works whether the list is on one
  # line (machine-written hosts/<host>/nix/kits.nix) or one entry per
  # line (hand-formatted kits/default-kits.nix, kits/simple-kits.nix)
  # -- `grep -o` never matches across a real newline on its own.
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

  progress_header "==> [3/3] Checking Kit activation drift..."
  set -- $effective
  total_effective=$#
  effective_i=0
  for name in "$@"; do
    effective_i=$((effective_i + 1))
    draw_progress "$effective_i" "$total_effective" "$name"
    cmd=""
    if [ -f "${kits_dir}/${name}/command" ]; then
      cmd="$(head -n1 "${kits_dir}/${name}/command")"
    elif printf '%s\n' "$simple_names" | grep -qFx "$name"; then
      cmd="$name"
    fi

    [ -n "$cmd" ] || continue

    if ! command -v "$cmd" >/dev/null 2>&1; then
      echo "WARNING: Kit '${name}' is installed but '${cmd}' isn't on PATH -- activate with 'dotfiles host rebuild-switch'?" >&2
      echo x >> "$problems_file"
    fi
  done
  clear_progress
fi

if [ -s "$problems_file" ]; then
  exit 1
fi
