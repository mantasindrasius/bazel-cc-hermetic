# The conformance example — one test per aspect of the toolchain API, and zig keeps the symbol table in fastbuild

**Date:** 2026-11-28
**Type:** Bug Fix
**Files:** `examples/conformance/`, `cc/private/families.bzl`, `.github/workflows/ci-macos.yml`, `docs/features/toolchains.md`, `docs/architecture.md`

Added `examples/conformance`, a conformance suite for the toolchain API
(node n9 of the `#bzlmod` stack, PR
[#11](https://github.com/mantasindrasius/bazel-cc-hermetic/pull/11)): one
test per aspect, each with a compile-time or byte-level assertion, across
two compilers in one module — zig for the linux x86_64 and linux aarch64
targets, Chromium clang for wasm32 — and five run modes
(`tests/run_examples.sh conformance` in `fastbuild`, `-c opt`, `-c dbg`, a
`--force_pic` build, and a command-line-flags mode). The aspects pinned:
per-target `copts`/`cxxopts`/`include_dirs` (and no leaking between
targets), per-target `linkopts` (`-Wl,-u` pulling an unreferenced archive
member in), a second target of the same compiler, a second compiler in the
same module, `cc_library` `copts` private / `defines` propagating /
`local_defines` not / `strip_include_prefix`, flag order
(toolchain < target < rule), `--copt`/`--cxxopt`/`--conlyopt` reaching the
right languages, `NDEBUG` exactly in opt, an exec-configuration `cc_binary`
running in a genrule, and `select()` on `@platforms//cpu` on the host and
through `platform_binary`. The full table of aspect → test lives in the
feature doc's [Conformance](../features/toolchains.md#conformance) section.

The suite found one defect, fixed here: a zig-built binary lost its whole
symbol table in fastbuild. Bazel's default `--strip=sometimes` passes
`-Wl,-S` (strip debug information only) at link, but zig's `cc` driver maps
every strip-flavoured linker flag — `-Wl,-S` and `-Wl,--strip-debug` alike —
to lld's strip-all `-s`, so the `.symtab` disappeared with the debug
sections. zig offers no strip-debug-only path (`zig objcopy --strip-debug`
is unimplemented for ELF; no flag spelling reaches lld undisguised), so the
zig family's `cxx` launcher preamble drops the strip-debug flag instead —
the same normalization the family already applies to `-pie`. A zig fastbuild
binary now keeps its `.symtab` and its debug info, where clang and gcc strip
only the debug sections; the size cost of the unstripped debug info in
fastbuild is the accepted deviation, documented in the preamble comment in
`cc/private/families.bzl` and in the feature doc. Clang and gcc families are
untouched.

`tests/run_examples.sh conformance` is green in all five modes (14/14 in
each of fastbuild, opt, dbg; the `--force_pic` build and the command-line
flags mode pass). `.github/workflows/ci-macos.yml` excludes `conformance`
on macOS (Linux-only compiler archives in this node); Linux CI runs it as
its own `example (conformance)` check.

**Verification:** V1-fail→pass — the probe of the suite against `main`
(n1–n4 merged) ran 13 of 14 tests green with `//:keeps_symbol_table_test`
red (`no symbol table (stripped?)`); after the zig fix every mode is green,
and `tests/run_examples.sh zig` and `… clang` still pass.

**Deferred answers** — decided under `#yolo`, awaiting review at wrap:
- `docs/deferred-answers/2026-11-28-zig-strip-debug-flag-drop.md` (Technical) — how should the zig family handle Bazel's `-Wl,-S`, which its driver maps to lld's strip-all → b) drop the flag in the launcher preamble; the fastbuild binary keeps `.symtab` and its debug sections
