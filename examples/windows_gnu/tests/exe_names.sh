#!/bin/sh
# Usage: exe_names.sh <linked program> <binary target> <platform_binary target>
set -eu
file=$1 binary=$2 wrapper=$3
[ "$(basename "$file")" = "$binary.exe" ] || { echo "linked program is named $(basename "$file"), expected $binary.exe"; exit 1; }
[ -f "$(dirname "$file")/$wrapper.exe" ] || { echo "no $wrapper.exe beside $file:"; ls "$(dirname "$file")"; exit 1; }
echo "ok: $binary.exe and $wrapper.exe"
