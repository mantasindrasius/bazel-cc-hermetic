#!/bin/sh
# Usage: crt.sh <file> static|dynamic   — whether the program imports the Visual C++ runtime DLL.
set -eu
file=$1 expected=$2
if grep -a -q -i 'vcruntime140.*\.dll' "$file"; then found=dynamic; else found=static; fi
[ "$found" = "$expected" ] || { echo "$file has the $found C runtime, expected $expected"; exit 1; }
echo "ok: $file has the $expected C runtime"
