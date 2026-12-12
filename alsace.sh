#!/usr/bin/env bash
# alsace: a tiny scripting language. written in bash.

set -o nounset -o pipefail

ALSACE_VERSION=0.1.0
SRC_NAME=-          # file name for error messages
MODE=run            # run | tokens | ast | repl

