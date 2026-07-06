# dotfiles host name

Print the current host's resolved identity. Every other host/kit command uses this instead of inlining `hostname`. Order: `$DOTFILES_HOST` env var, then `~/.dotfiles-host` file, then `$WSL_DISTRO_NAME` (if set), then plain `hostname`.
