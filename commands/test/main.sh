#!/bin/sh
set -eu
exec bats "${RUN_ROOT}/tests/"
