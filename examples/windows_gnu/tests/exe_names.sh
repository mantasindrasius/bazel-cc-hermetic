#!/bin/sh
# Usage: exe_names.sh <platform_binary's executable> <binary target> <platform_binary target>
# The linked program is a runfile beside platform_binary's own executable.
set -eu
file=$1 binary=$2 wrapper=$3
[ "$(basename "$file")" = "$wrapper.exe" ] || { echo "platform_binary's executable is named $(basename "$file"), expected $wrapper.exe"; exit 1; }
[ -f "$(dirname "$file")/$binary.exe" ] || { echo "no $binary.exe beside $file:"; ls "$(dirname "$file")"; exit 1; }
echo "ok: $binary.exe and $wrapper.exe"
