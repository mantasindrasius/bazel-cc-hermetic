#!/bin/sh
# Usage: elf_machine.sh <file> <e_machine>   — the file is an ELF whose e_machine equals the number.
set -eu
file=$1 expected=$2
magic=$(od -An -tx1 -N4 "$file" | tr -d ' \n')
[ "$magic" = "7f454c46" ] || { echo "not an ELF file: $file (magic $magic)"; exit 1; }
set -- $(od -An -tu1 -j18 -N2 "$file")
machine=$(( $1 + 256 * $2 ))
[ "$machine" = "$expected" ] || { echo "e_machine is $machine, expected $expected: $file"; exit 1; }
echo "ok: $file is ELF e_machine $machine"
