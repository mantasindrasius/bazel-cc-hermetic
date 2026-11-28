#!/bin/sh
# Runs a binary and checks that its output contains the expected text.
# Usage: run_prints.sh <binary> <expected text>
set -eu
out=$("$1")
case "$out" in
  *"$2"*) echo "ok: $1 printed '$2'" ;;
  *) echo "FAIL: $1 printed '$out', expected '$2'"; exit 1 ;;
esac
