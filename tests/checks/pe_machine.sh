#!/bin/sh
# Usage: pe_machine.sh <file> <machine>   — the file is a PE image whose machine field equals the number
# (34404 is x86_64, 43620 is arm64).
set -eu
file=$1 expected=$2
magic=$(od -An -tx1 -N2 "$file" | tr -d ' \n')
[ "$magic" = "4d5a" ] || { echo "not a PE file: $file (magic $magic)"; exit 1; }
set -- $(od -An -tu1 -j60 -N4 "$file")
offset=$(( $1 + 256 * $2 + 65536 * $3 + 16777216 * $4 ))
signature=$(od -An -tx1 -j"$offset" -N4 "$file" | tr -d ' \n')
[ "$signature" = "50450000" ] || { echo "no PE signature in $file (found $signature)"; exit 1; }
set -- $(od -An -tu1 -j$((offset + 4)) -N2 "$file")
machine=$(( $1 + 256 * $2 ))
[ "$machine" = "$expected" ] || { echo "PE machine is $machine, expected $expected: $file"; exit 1; }
echo "ok: $file is PE machine $machine"
