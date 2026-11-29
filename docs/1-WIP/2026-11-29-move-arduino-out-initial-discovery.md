# Initial discovery — move the Arduino framework support out

**Date**: 2026-11-29 · companion of `2026-11-29-move-arduino-out.md`

## What is Arduino-specific

- `arduino/` — `defs.bzl`, `firmware.bzl`, `prelink.bzl`, `file_dir.bzl`, `arduino_library_test.bzl`,
  the Go tools (`boardgen`, `cmd/board_gen`, `elf2bin`, `ota`, `parttool`, `prelink`), `private/`
  (the esptool selector), `testdata/` (golden cores).
- `examples/arduino_esp32`, `arduino_esp32_2x`, `arduino_esp8266`, `arduino_lora`, `arduino_nrf52`,
  `arduino_stm32`.
- `tests/fixtures/arduino_image_format_without_objcopy/` (picked up by `tests/extension_errors_test.sh`
  from the fixtures directory).
- `MODULE.bazel`: `rules_go`, `gazelle`, `go_sdk`, `go_deps` (`go.mod`, `go.sum` — the only Go code is
  under `arduino/`), and the three `esptool_*` `http_archive` repos.
- `docs/features/arduino.md`; Arduino sections in `README.md`, `docs/architecture.md`,
  `docs/features/toolchains.md`, `AGENTS.md`, `.github/workflows/ci.yml`, `ci-macos.yml` (the
  `arduino` example group).
- Deferred-work records about Arduino: 9 files in `docs/deferred-answers/` (`*arduino*`,
  `2026-11-28-esp8266-sketch-symbols-unmangled.md`) and
  `docs/todo/2026-11-29-boardgen-bundled-library-hpp-headers.md`.

## What stays — generic, used by the Arduino rules from outside

- The `cc` hub (`cc/private/hub_repo.bzl`): `targets.bzl` (`TARGET_FAMILIES`,
  `FAMILIES_WITH_OBJCOPY`), the per-target `objcopy_<target>` aliases, `target_<name>` platforms,
  `tool_<owner>_<host>_<role>`. Any rule that runs the target toolchain's objcopy uses them; the
  new module reads them with `use_repo(cc, "cc_toolchains")`.
- `tests/checks/*.sh` — non-Arduino examples use them too (`multi_toolchain`, `nrf52_*`,
  `stm32_cube`, `esp_idf`), and the new module's examples refer to them as
  `@bazel_cc_hermetic//tests/checks:<name>.sh`.
- `cc/defs.bzl` `cc_target_binary` — the Arduino firmware rule loads it as
  `@bazel_cc_hermetic//cc:defs.bzl`.

## The new home

`github.com/mantasindrasius/bazel-arduino-framework`, module `bazel_arduino_framework`, created
from this repo's history with `git filter-repo` (39 commits). It depends on this module with
`bazel_dep` + `git_override` pinned to `5960394` (the last commit with `arduino/`).
