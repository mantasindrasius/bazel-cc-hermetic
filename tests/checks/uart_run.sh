#!/bin/sh
# Usage: uart_run.sh qemu   <qemu-system-arm> <elf> <machine>[:<serial-index>] <line>
#        uart_run.sh renode <renode>          <elf> <repl>:<uart-path>  <line> [<hex loaded first>]
# The shared emulator UART runner: boots the firmware with the UART written to a file, passes as
# soon as the file contains <line>, and reports how long the line took — `after <t> s (limit <L> s)`
# on success and on timeout. The limit is UART_RUN_TIMEOUT seconds (default 20); a slow host can
# raise it without editing the test. The emulator is stopped either way.
set -eu
mode=$1 tool=$2 elf=$3 where=$4 line=$5 first=${6:-}
case $tool in /*) ;; *) tool="$PWD/$tool" ;; esac
case $elf in /*) ;; *) elf="$PWD/$elf" ;; esac
out="${TEST_TMPDIR:-${TMPDIR:-/tmp}}/uart.txt"
limit=${UART_RUN_TIMEOUT:-20}
case $limit in
  ''|*[!0-9]*|0)
    echo "uart_run.sh: UART_RUN_TIMEOUT must be a positive integer of seconds (got '$limit')" >&2
    exit 2
    ;;
esac
: > "$out"
case $mode in
  qemu)
    machine=${where%%:*} index=0
    [ "$machine" = "$where" ] || index=${where#*:}
    serials=""
    i=0
    while [ "$i" -lt "$index" ]; do serials="$serials -serial null"; i=$((i + 1)); done
    # shellcheck disable=SC2086
    "$tool" -M "$machine" -nographic -monitor none $serials -serial "file:$out" -kernel "$elf" &
    ;;
  renode)
    repl=${where%%:*} uart=${where#*:} load_first=""
    if [ -n "$first" ]; then
      case $first in /*) ;; *) first="$PWD/$first" ;; esac
      load_first="sysbus LoadHEX @$first;"
    fi
    # The console exits at end of input: keep its stdin open for the whole wait.
    sleep "$limit" | "$tool" --disable-gui --console --plain -e "mach create; machine LoadPlatformDescription @$repl; $load_first sysbus LoadELF @$elf; $uart CreateFileBackend @$out true; start" > "${out}.log" 2>&1 &
    ;;
  *) echo "unknown mode: $mode"; exit 2 ;;
esac
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
start=$(date +%s)
while :; do
  if grep -qF "$line" "$out" 2>/dev/null; then
    now=$(date +%s)
    echo "ok: $mode printed '$line' after $((now - start)) s (limit $limit s)"
    exit 0
  fi
  kill -0 "$pid" 2>/dev/null || break
  now=$(date +%s)
  [ $((now - start)) -ge "$limit" ] && break
  sleep 0.5
done
now=$(date +%s)
echo "FAIL: $mode did not print '$line' after $((now - start)) s (limit $limit s). UART output:"
cat "$out"
[ -f "${out}.log" ] && tail -n 20 "${out}.log"
exit 1
