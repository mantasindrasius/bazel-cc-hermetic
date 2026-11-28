#!/bin/sh
# Usage: no_dynamic_cxx_runtime.sh <file>   — the binary does not load libstdc++ or libc++ dynamically
# (their names would appear in the ELF dynamic string table).
set -eu
file=$1
if grep -a -q -E 'libstdc\+\+\.so|libc\+\+\.so' "$file"; then
  echo "dynamic C++ runtime referenced by $file:"; grep -a -o -E 'lib(stdc|c)\+\+\.so[.0-9]*' "$file" | sort -u
  exit 1
fi
echo "ok: $file has no dynamic C++ runtime"
