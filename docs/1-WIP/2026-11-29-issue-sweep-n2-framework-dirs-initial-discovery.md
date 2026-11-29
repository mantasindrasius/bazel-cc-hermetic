# Initial discovery — 2026-11-29-issue-sweep-n2-framework-dirs

Exploration 1 is the whole-work discovery of #issue-sweep, copied in full; n2's own follow-up is Exploration 2.


**Date**: 2026-11-29 · **Base**: `main` @ `af5580e`

## Conclusions

- **#46** — `cc/private/archive_repo.bzl` `_keep_prefixes` (l.83) normalizes `keep` entries as literal
  `/`-separated paths; `_kept`/`_unwanted_paths` (l.106–136) prune every entry outside them. A glob
  entry (`usr/lib/**`) is one literal path that matches nothing, so the whole archive is pruned and
  the repository still loads. Nothing checks that a prefix matched. The attribute docs already say
  "path prefixes" (`cc/extensions.bzl:27`, `archive_repo.bzl:277`) — the doc half of #46 holds on
  `af5580e`. Test home: `tests/archive_repo_test.sh` (scratch workspace, `file://` tarball; CI
  `ci.yml:52`). No example uses `keep`.
- **#45** — `cc/private/hub_repo.bzl` `_dir_args_lines` (l.270–354) renders `sysroot_include_dirs`
  as `-isystem` (`subdirectory` of `@<sysroot>//:root` + `cc_args` with
  `allowlist_include_directories`) and `sysroot_lib_dirs` as `-L` on link. Nothing passes
  `-iframework`/`-F`, so `<Name/x.h>` never resolves against `<Name>.framework/Headers`. The
  attribute list is `cc/extensions.bzl:50–75`; the "dirs without sysroot" check is l.166–175 with
  fixture `tests/fixtures/sysroot_dirs_without_sysroot` (run by `tests/extension_errors_test.sh`).
  `examples/zig/MODULE.bazel` pins zig 0.17.1 for linux/macos hosts and has an `aarch64-macos` target.
  `docs/todo/2026-11-29-macos-host-sysroot-recipe.md` names `-F` for the same SDK case.
- **#13 req 6** — `arduino/firmware.bzl` `arduino_project` (l.403) passes `srcs` straight to a
  `cc_binary`; `.ino` is not accepted. `arduino/defs.bzl` re-exports the rules. Go tools live under
  `arduino/<tool>/` (`go_library`) + `arduino/<tool>/cmd/<tool>/` (`go_binary`), e.g. `prelink`,
  `elf2bin`, `ota`, `parttool`. `examples/arduino_stm32` runs a sketch in QEMU (`sketch_qemu_*`
  targets with `src/qemu_clock_override.cpp`) and checks a UART line.

## Exploration 1

- `gh issue view 46/45/13`; `grep keep cc/`; `sed archive_repo.bzl 75–250`; `tests/archive_repo_test.sh`.
- `grep sysroot cc/private/*.bzl`; `hub_repo.bzl 270–354`; `extensions.bzl 50–75, 160–180`;
  `tests/fixtures/sysroot_dirs_without_sysroot/expected_error.txt`.
- `arduino/firmware.bzl 400–470`; `arduino/defs.bzl`; `examples/arduino_stm32/BUILD.bazel`;
  `arduino/prelink/{,cmd/prelink/}BUILD.bazel`.
- Records: `docs/todo/*` (2), `docs/code-issues/` (empty), `docs/deferred-answers/*` (none open on these files).

## Exploration 2 — n2 (#45)

- `_dir_args_lines` emits, per `sysroot_include_dirs` entry, a `subdirectory(parent = "@<sysroot>//:root", path = d)`
  and a `cc_args` on `_COMPILE` with `args = ["-isystem", "{dir}"]`, `data` and
  `allowlist_include_directories` (so header-inclusion checking accepts the framework headers);
  per `sysroot_lib_dirs` entry a `cc_args` on `_LINK` with `-L{dir}`. The arg labels are collected in
  the toolchain's args list at `hub_repo.bzl:440–443`. `sysroot_framework_dirs` follows the same two shapes.
- `cc/extensions.bzl:166–175` fails `sets sysroot_include_dirs but declares no sysroot`; the new
  attribute joins that list. Fixture pattern: `tests/fixtures/sysroot_dirs_without_sysroot/`
  (`MODULE.bazel`, `BUILD.bazel`, `expected_error.txt`).
- `examples/zig/MODULE.bazel:14–36` pins zig 0.17.1 (linux x86_64 sha `3581863e…`, macos aarch64,
  macos x86_64); l.62–68 declare `macos_aarch64` (`triple = "aarch64-macos"`). zig cross-compiles to
  `aarch64-macos` from Linux, so a Linux CI job can compile against a synthetic framework.
- Clang (and so `zig cc`) resolves `#include <Foo/foo.h>` from `-iframework <dir>` / `-F <dir>`
  as `<dir>/Foo.framework/Headers/foo.h`. Whether zig 0.17.1's argument parser passes
  `-iframework` through is checked by the red commit; the interview pre-decided `-F` on compile if not.
