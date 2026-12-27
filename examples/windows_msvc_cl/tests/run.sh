#!/bin/sh
# Usage: run.sh <program> <expected output>
set -eu
out=$("./$1" | tr -d '\r')
[ "$out" = "$2" ] || { echo "$1 printed '$out', expected '$2'"; exit 1; }
echo "ok: $1 printed '$out'"
