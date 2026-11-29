# 2026-11-28 — the Renode UART runners' 20 s wait bound is flaky under host load (arduino_stm32, arduino_nrf52)

**Kind:** Code quality
**Source:** n8 wrap (`/pr-wrap` step 2 verification, PR #29, stack `#arduino` node 8/8) and the n8 post-wrap reliability check
**Status:** Open

## What was found

The Renode UART runners (`examples/arduino_stm32/tests/uart_run.sh` and its
copy `examples/arduino_nrf52/tests/uart_run.sh`) fail intermittently on a
loaded machine: they give the emulator 20 s to print the sketch's line, and
Renode's emulation is throttled by CPU contention. Evidence:

- `examples/arduino_stm32//:sketch_renode_uart_test`: 1 of 3 local runs
  failed (`FAIL: renode did not print 'arduino_stm32: hello from
  Nucleo-F411RE' within 20 s`, the log's UART output holding the Renode
  banner only — the machine was created and the ELF loaded, nothing printed
  in the window); the 2 retries passed, and CI is green for it on the
  identical base head (`7c8251c`, run 46207669563, Linux).
- `examples/arduino_nrf52//:sketch_renode_uart_test`: the orchestrator
  reported one failure after 22.5 s on the pre-rebase head `8c614c1` (the
  other 4 tests passed). The post-wrap reliability check on the wrapped head
  (`3b2ccbf`): three consecutive `tests/run_examples.sh arduino_nrf52` runs
  (fastbuild and `-c opt` each) all passed, and three single-test runs with
  `--cache_test_results=no` all passed at 8.5 s, 7.6 s and 5.1 s of test
  time on an idle machine — the UART line lands ~3–6 s after the emulator
  starts, well inside the 20 s limit, so the limit was not moved.

The ELF is fine in every case (`sketch_qemu_uart_test` and the ELF tests
pass, `generated_core_up_to_date_test` passes). The loaded host is the
variable.

## Impact

A green branch can read red locally on a busy machine; a developer or an
agent may chase a non-defect.

## What is left

- Raise the UART wait bound or make the wait condition poll the backend file
  until a quiet period, so a loaded host does not fail the run — in both
  runners (they are copies of one script shape).

**Progress:** deferred to a follow-up PR (n8 wrap decision, 2026-11-29) —
the stm32 runner belongs to the n7 example's own test suite (PR #28's
surface), and the nrf52 runner's single failure was seen only under a loaded
host with the line arriving at ~3–6 s when the machine is idle, so moving
its bound was not justified by the evidence. Plan pointer: raise the bound
or poll the backend file until quiet in both `uart_run.sh` copies (and the
QEMU runner, which shares the loop), keeping the fail-fast on emulator exit.

## What would close it

The Renode runners pass reliably under an artificial load (e.g. a concurrent
build) on this machine, and their wait bound no longer depends on wall-clock
slack.
