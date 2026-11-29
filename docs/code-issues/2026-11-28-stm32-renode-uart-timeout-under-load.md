# 2026-11-28 — arduino_stm32's sketch_renode_uart_test is flaky under load

**Kind:** Code quality
**Source:** n8 wrap (`/pr-wrap` step 2 verification, PR #29, stack `#arduino` node 8/8)
**Status:** Open

## What was found

`examples/arduino_stm32//:sketch_renode_uart_test` fails intermittently on a loaded machine:
`FAIL: renode did not print 'arduino_stm32: hello from Nucleo-F411RE' within 20 s` — 1 of 3
local runs failed (the 2 retries passed). The ELF is fine (`sketch_qemu_uart_test` passes,
`generated_core_up_to_date_test` passes), and the same test passes in CI on the identical
base head (`7c8251c`, run 46207669563, job `example (arduino_stm32)`, Linux). Renode's
emulation is timing-sensitive; the 20 s bound is tight when other workloads share the host.

## Impact

A green branch can read red locally on a busy machine; a developer or an agent may chase a
non-defect.

## What is left

- Raise the UART wait bound or make the wait condition poll the backend file until a quiet
  period, so a loaded host does not fail the run.

**Progress:** deferred to a follow-up PR (n8 wrap decision, 2026-11-29) — the test belongs to
the n7 example's own test suite (PR #28's surface); widening this PR's diff to a
predecessor-owned test late would grow a reviewed diff without need. Plan pointer: raise the
bound or poll the backend file until quiet in `examples/arduino_stm32/tests/uart_run.sh`
(or its Renode runner), and mirror the change in the other Renode runners.

## What would close it

The test passes reliably under an artificial load (e.g. a concurrent build) on this machine,
and the Renode runners' wait bound no longer depends on wall-clock slack.
