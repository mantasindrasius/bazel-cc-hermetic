#!/bin/sh
# Usage: run_wasm.sh <wasmtime> <module> <expected stdout line>
set -eu
wasmtime=$1 module=$2 expected=$3
actual=$("$wasmtime" run "$module")
[ "$actual" = "$expected" ] || { echo "expected '$expected', got '$actual'"; exit 1; }
echo "ok: $module printed '$actual'"
