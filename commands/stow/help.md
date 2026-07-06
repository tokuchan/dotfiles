Run GNU Stow inside run.sh's own container, pinned to a known-good version.

Dispatches into the container by default (no `dispatch = host`) rather than trusting whatever `stow` is on PATH -- the system-packaged stow on Ubuntu/Debian (2.3.1 as of this writing) has a real bug in `--dotfiles` mode when merging into an already-populated target directory (confirmed via a minimal repro; fixed in 2.4.1). Needs `--mirror "$HOME"` passed at the top level, since stow writes outside the project directory and the container only auto-mounts CWD/project root.
