#!/bin/sh
set -eu
# Single source of truth for "what host am I" -- every host/kit command
# calls this instead of inlining `hostname`. Order: an explicit pinned
# override first (handles any machine where the OS-reported name is
# wrong or ambiguous), then WSL's own distro name (keeps multiple WSL
# distros on one Windows host distinct even when they'd otherwise share
# its hostname), then plain hostname. See CONTEXT.md ("Host Name
# Resolution").
if [ -n "${DOTFILES_HOST:-}" ]; then
  printf '%s\n' "$DOTFILES_HOST"
elif [ -f "${HOME}/.dotfiles-host" ]; then
  head -n1 "${HOME}/.dotfiles-host"
elif [ -n "${WSL_DISTRO_NAME:-}" ]; then
  printf '%s\n' "$WSL_DISTRO_NAME"
else
  hostname
fi
