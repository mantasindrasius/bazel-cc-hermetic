#!/bin/sh
# Usage: same_lines.sh <actual> <expected>   — the two files hold the same lines, in order.
set -eu
if diff "$2" "$1"; then
  echo "ok: $1 equals $2"
else
  echo "the lines of $1 (+) differ from $2 (-)"
  exit 1
fi
