#!/bin/sh
# Usage: toolchain_path.sh <probe output file> <expected substring>
# Passes when the probe's resolved compiler path contains the expected substring.
set -eu
path=$(cat "$1")
case "$path" in
  *"$2"*) echo "ok: resolved $path" ;;
  *) echo "FAIL: resolved '$path', expected a path containing '$2'" >&2; exit 1 ;;
esac
