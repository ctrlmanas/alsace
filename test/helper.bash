# shellcheck shell=bash
ALSACE="$BATS_TEST_DIRNAME/../alsace"

# alsace CODE: runs a one-liner and leaves $status, $output, $lines (stderr included)
alsace() { run "$ALSACE" -e "$1"; }