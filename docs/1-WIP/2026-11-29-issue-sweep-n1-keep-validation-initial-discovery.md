# Initial discovery — 2026-11-29-issue-sweep-n1-keep-validation

Exploration 1 is the whole-work discovery of #issue-sweep, copied in full; n1's own follow-up is Exploration 2.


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

## Exploration 2 — n1 (#46)

- The prune runs in `_cc_archive_impl` right after `download_and_extract` (`archive_repo.bzl:212–218`):
  `_unwanted_paths(_tree_paths(rctx), _keep_prefixes(rctx.attr.keep))`. `_tree_paths` already lists
  every path of the extracted tree, so "does a prefix match anything" is a membership check on that
  list — no new `find`.
- The tag in `cc/extensions.bzl` forwards `keep = tag.keep` (l.101, l.283) to the repository rule;
  validation belongs in the repository rule, where the tree exists (an unmatched prefix cannot be
  known at extension time).
