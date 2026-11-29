#!/bin/sh
# Tests tests/checks/uart_run.sh against a fake emulator: a script that writes the line to the
# UART file after a delay, the way qemu does with `-serial file:<path>`.
# Usage: uart_run_test.sh <uart_run.sh>
set -eu
runner=$1
case $runner in /*) ;; *) runner="$PWD/$runner" ;; esac
work="${TEST_TMPDIR:-${TMPDIR:-/tmp}}/uart_run_test"
rm -rf "$work"; mkdir -p "$work"
fake="$work/fake-qemu"
# The fake takes qemu's arguments, finds `-serial file:<path>`, sleeps FAKE_DELAY seconds,
# and writes the line.
cat > "$fake" <<'FAKE'
#!/bin/sh
out=""
while [ $# -gt 0 ]; do
  case $1 in
    -serial) case $2 in file:*) out=${2#file:} ;; esac; shift ;;
  esac
  shift
done
sleep "${FAKE_DELAY:-1}"
echo "fake: hello" >> "$out"
sleep 30
FAKE
chmod +x "$fake"
: > "$work/fw.elf"
fails=0

# 1. The line arrives after ~1 s: pass, and report the elapsed time and the limit.
if out=$(FAKE_DELAY=1 sh "$runner" qemu "$fake" "$work/fw.elf" netduinoplus2 "fake: hello" 2>&1); then
  echo "$out"
  echo "$out" | grep -Eq 'after [0-9]+(\.[0-9]+)? s \(limit 20 s\)' || { echo "FAIL 1: no timing in the success line"; fails=1; }
else
  echo "$out"; echo "FAIL 1: the runner failed although the line arrived"; fails=1
fi

# 2. UART_RUN_TIMEOUT=1 with a 3 s fake: fail, and report the elapsed time and the limit.
if out=$(UART_RUN_TIMEOUT=1 FAKE_DELAY=3 sh "$runner" qemu "$fake" "$work/fw.elf" netduinoplus2 "fake: hello" 2>&1); then
  echo "$out"; echo "FAIL 2: the runner passed although the line came after the limit"; fails=1
else
  echo "$out"
  echo "$out" | grep -Eq 'after [0-9]+(\.[0-9]+)? s \(limit 1 s\)' || { echo "FAIL 2: no timing or limit in the failure line"; fails=1; }
fi

[ "$fails" -eq 0 ] && echo "ok: uart_run.sh reports its timing and honours UART_RUN_TIMEOUT"
exit "$fails"
