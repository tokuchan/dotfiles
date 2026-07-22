# dotfiles

Simple repository of my NIX, Docker, and dotfiles setup.

# Quick Start

Dotfiles uses a special POSIX script, called run.sh, to manage everything.
There's already a permanent symlink in place, called './dotfiles', that will
point to the right place; but you have to set that up. To do so, just run:

```bash
git submodule update --init --recursive
```

That will prepare the run.sh submodule, and then the link will just work.

# Getting more information

Run `./dotfiles` for more info.
