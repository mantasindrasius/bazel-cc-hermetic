#!/bin/sh
# Usage: run_wasm.sh <wasmtime> <module> <expected stdout line>
# The module runs in wasmtime, exits 0, and prints exactly the expected line.
set -eu
wasmtime=$1 module=$2 expected=$3
actual=$("$wasmtime" run "$module")
[ "$actual" = "$expected" ] || { echo "expected '$expected', got '$actual'"; exit 1; }
echo "ok: $module printed '$actual'"
