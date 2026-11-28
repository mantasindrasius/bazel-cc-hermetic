#!/bin/sh
# Usage: macho_arm64.sh <file>   — the file is a 64-bit Mach-O for ARM64 (cputype 0x0100000c).
set -eu
file=$1
magic=$(od -An -tx1 -N4 "$file" | tr -d ' \n')
[ "$magic" = "cffaedfe" ] || { echo "not a 64-bit Mach-O file: $file (magic $magic)"; exit 1; }
cputype=$(od -An -tx1 -j4 -N4 "$file" | tr -d ' \n')
[ "$cputype" = "0c000001" ] || { echo "cputype bytes are $cputype, expected 0c000001 (ARM64): $file"; exit 1; }
echo "ok: $file is Mach-O ARM64"
