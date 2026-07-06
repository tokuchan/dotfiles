#!/bin/sh
set -eu
find "${RUN_ROOT}" -name '*.nix' -print0 | xargs -0 nixfmt
