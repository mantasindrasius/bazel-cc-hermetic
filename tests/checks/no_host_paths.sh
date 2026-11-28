#!/bin/sh
# Usage: no_host_paths.sh <file>   — no absolute host toolchain path is embedded in the binary.
# A path inside an archive repo (".../<repo>/usr/include") does not count: only "/usr/..." at the start
# of a string.
set -eu
file=$1
pattern='(^|[^A-Za-z0-9_.+-])/usr/(include|lib/gcc|lib/x86_64-linux-gnu|local/include)'
if grep -a -q -E "$pattern" "$file"; then
  echo "host path embedded in $file:"; grep -a -o -E "$pattern[^[:cntrl:] ]*" "$file" | sort -u | head -5
  exit 1
fi
echo "ok: $file embeds no host path"
