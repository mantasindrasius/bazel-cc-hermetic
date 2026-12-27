#!/bin/sh
# Usage: dll_name.sh <file>...   — one of the files is greeting_shared.dll, and it is a PE file.
set -eu
for file in "$@"; do
  if [ "$(basename "$file")" = "greeting_shared.dll" ]; then
    [ "$(od -An -tx1 -N2 "$file" | tr -d ' \n')" = "4d5a" ] || { echo "$file is not a PE file"; exit 1; }
    echo "ok: $file"
    exit 0
  fi
done
echo "no greeting_shared.dll among: $*"
exit 1
