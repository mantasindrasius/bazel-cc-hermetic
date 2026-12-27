#!/bin/sh
# Usage: run_node.sh <node> <program.js> <expected stdout>
# The program exits 0 and prints exactly the expected text.
set -eu
node=$1 program=$2 expected=$3
actual=$("$node" "$program")
[ "$actual" = "$expected" ] || { echo "expected '$expected', got '$actual'"; exit 1; }
echo "ok: $program printed '$actual'"
