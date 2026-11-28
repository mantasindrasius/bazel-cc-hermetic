# 2026-11-28 — the generated-core acceptance in examples/arduino_esp32 (blink against `esp32_core_generated` + the ELF test)

**Category:** Deferred scope
**Source:** `docs/1-WIP/2026-11-28-arduino-n2-arduino-board-generator.md` (PR #15, stack `#arduino` node 2/5)
**Touches:** `examples/arduino_esp32/BUILD.bazel`, `examples/arduino_esp32/tests/generated_core_elf.sh`, `examples/arduino_esp32/esp32_core.generated.BUILD`, `arduino/boardgen/render.go`, `arduino/testdata/golden/*`
**Consent:** n/a as to the format (the run's instruction was "do not change the goldens or the tests; make the generator produce them", so the blocking format decision went to `docs/deferred-answers/2026-11-28-arduino-n2-generated-core-build-format.md`, Status: Awaiting supervisor); the deferral of the blocked wiring follows from that record per the `#yolo` contract ("finish what does not depend on it")
**Status:** Open

## What is left

Wire `examples/arduino_esp32` so the sketch builds against the GENERATED core BUILD file,
per the changeset's acceptance:

- `cc_binary(name = "blink_generated", deps = ["@esp32_core_generated//:core"], additional_linker_inputs = ["@esp32_core_generated//:ld_scripts"])` and its `platform_binary` `blink_generated_esp32`;
- `//:generated_core_elf_test` — the ELF of that binary is Xtensa (e_machine 94) and defines `app_main`, `_Z5setupv`, `_Z4loopv` (the example's `tests/elf_symbols.sh` plus `tests/checks/elf_machine.sh`; a `tests/generated_core_elf.sh` wrapper was drafted and removed with this deferral);
- whatever shape changes the format decision brings, applied to `arduino/boardgen/render.go`, the seven golden files under `arduino/testdata/golden/` and the checked-in `esp32_core.generated.BUILD` (regenerate all of them with the tool — never hand-edit).

## Why it could not be done now

The golden format, as pinned, produces a BUILD file that cannot analyze or link a real
core (the `$(execpath)` ld scripts are not declared prerequisites of `:core`; the SDK
libraries need the recipe's `--start-group`, which the format does not carry) — evidence
and options in the deferred-answer record. Every route around it changes the generated
text, i.e. the goldens or the tests, which this run was forbidden to touch; keeping the
wiring in place instead would have left the whole example red for a decision nobody in
the run could make.

## What was done instead

Everything that does not depend on the decision:

- `arduino/boardgen`, `arduino_library` and all 7 of their tests — green (commit `4199db8`).
- `examples/arduino_esp32/esp32_core.generated.BUILD` — the tool's real output for 1.0.6 / `esp32`, checked in the golden shape (it loads; nothing analyzes it yet).
- `examples/arduino_esp32/MODULE.bazel` — the second `http_archive` `esp32_core_generated` using the generated file.
- `//:generated_core_up_to_date_test` + `tests/board_gen_up_to_date.sh` — re-runs `board_gen` with the recorded arguments and diffs; passing.
- `esp32_core.BUILD` — a `core_dir` filegroup (the whole extracted core) that the up-to-date test reads the core directory through.
- `.bazelrc` — `--incompatible_disallow_empty_glob=false`: the golden format emits the source-type globs unconditionally and this core has no `.S` sources and a header-only variant, so the globs must be allowed to be empty the moment the generated file is analyzed.

No code markers were left; the blocked state lives in this record and the deferred answer.

## When it becomes possible

When the supervisor answers the deferred-answer record: the pick says which shape
`render.go` emits, the goldens and the checked-in file are regenerated with the tool, and
the wiring above lands — in this worktree or a successor node's.
