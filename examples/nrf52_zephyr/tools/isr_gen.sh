#!/bin/sh
# Runs Zephyr's gen_isr_tables.py over the preliminary link of THIS build
# (see the gen_isr_tables genrule): the export's own ISR table carries the
# configuring build's baked ISR addresses, which mean nothing in another link.
#
# Usage: isr_gen.sh <python> <gen_isr_tables.py> <pre0-elf> <isr_tables.c> \
#          <isr_tables_vt.ld> <isr_tables_swi.ld> [gen_isr_tables args...]
set -eu

py=$1
gen=$2
kernel=$3
shift 3
out_c=$1
out_vt=$2
out_swi=$3
shift 3

# The pinned Python's wheels (pyelftools reads the ELF) sit next to its bin/.
PYTHONPATH="$(dirname "$(dirname "$py")")/site-packages"
export PYTHONPATH

exec "$py" "$gen" --kernel "$kernel" \
  --output-source "$out_c" \
  --linker-output-files "$out_vt" "$out_swi" \
  "$@"
