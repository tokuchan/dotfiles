Print the current host's resolved identity.

Order: `$DOTFILES_HOST` env var, then `~/.dotfiles-host` file, then `$WSL_DISTRO_NAME` (if set), then plain `hostname`. Every other host/kit command uses this instead of inlining `hostname`.
