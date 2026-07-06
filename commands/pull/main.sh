#!/bin/sh
set -eu
git -C "${RUN_ROOT}" pull --ff-only
