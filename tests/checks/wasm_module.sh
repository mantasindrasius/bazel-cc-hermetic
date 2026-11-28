#!/bin/sh
# Usage: wasm_module.sh <file> [<name>...]   — the file is a WebAssembly v1 module and contains each name
# (an export or import name; names are stored as plain bytes in the module).
set -eu
file=$1; shift
header=$(od -An -tx1 -N8 "$file" | tr -d ' \n')
[ "$header" = "0061736d01000000" ] || { echo "not a WebAssembly v1 module: $file (header $header)"; exit 1; }
for name in "$@"; do
  grep -a -q -- "$name" "$file" || { echo "name '$name' not found in $file"; exit 1; }
done
echo "ok: $file is a wasm v1 module with: $*"
