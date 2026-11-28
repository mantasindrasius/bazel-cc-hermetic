# 2026-11-28 — the which_compiler fixture is optimized out of the binary at -O2

**Kind:** Technical
**Source:** `docs/1-WIP/2026-11-28-arduino-n1-multi-toolchain-wrappers.md` (PR #14, stack `#arduino` node 1/5)
**Asked by:** `/green` row 3
**Touches:** `examples/multi_toolchain/src/which_compiler.c`
**Status:** Awaiting supervisor
**Decision:** fix the fixture — main reads the marker through a volatile pointer

## Question

The invocation for this green run said "Do NOT change the tests". In the `-c opt` mode of
`tests/run_examples.sh` (a default mode; the done condition requires all three modes to pass),
`//:pick_clang_test` and `//:pick_zig_test` fail — but not because of the wrapper rules: the
toolchain selection is correct (the fastbuild binaries carry the right per-compiler strings).
`src/which_compiler.c` records which compiler built the binary in a `static const char[]` that
`main` only reads as `kBuiltBy[0] == 0`; at `-O2` every conforming compiler folds that to a
constant and drops the literal from the binary's bytes, so the tests' byte grep finds nothing.
The tests (the `sh_test` rules and scripts) are fine; the fixture they examine is fragile.

May I change the fixture `src/which_compiler.c` (not the tests) so the marker survives `-O2`?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) | Fix the fixture: read the marker through a `volatile` pointer | The assertions stay byte-identical; the marker becomes observable in every mode; one example source file changes — the letter of "do not change the tests" is touched, its spirit is not |
| b) | Halt the row ⛔ | The run stops with 2 of 9 tests red in `-c opt` only; the fix is a one-liner the supervisor could approve instantly |
| c) | Change the toolchains' `-c opt` args so constants survive | Never — it would degrade every consumer's optimization to satisfy one fixture |

**Asker's pick:** a) — the fixture is example source (the changeset's affected files list
`examples/multi_toolchain/**` as implementation surface), the test rules and scripts are
untouched, and the assertion's intent (which compiler built the binary) is preserved and now
holds in all three modes.

## What was built on it

- `examples/multi_toolchain/src/which_compiler.c` — `main` reads `kBuiltBy` through a
  `volatile const char *` (commit `7fad413`).
- The green run's done condition: all three `tests/run_examples.sh` modes pass
  (`/tmp` log; 9/9 tests in `test //...` and `test -c opt //...`, `build --force_pic //...` green).

## To override

If the supervisor prefers b) or a different fixture design: revert `main` in that file to the
one-line form and re-decide; nothing else depends on the volatile read. The `-c opt` mode will
then fail again for these two tests unless the fixture keeps the literal observable some other
way (e.g. `puts`), which would change what the sh_tests assert (binary bytes vs output).
