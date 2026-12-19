#!/bin/sh
# Usage: contains_string.sh <file> <string>   — the file contains the string (bytes, anywhere).
set -eu
grep -a -q -F -- "$2" "$1" || { echo "'$2' not found in $1"; exit 1; }
echo "ok: $1 contains '$2'"
