# 2026-11-28 — zig fastbuild loses the symbol table: translate Bazel's strip-debug flag or drop it?

**Kind:** Technical
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n9-conformance-example.md` (PR #11, stack `#bzlmod` node 9/10)
**Asked by:** `/green` row 3 — the fix for the `//:keeps_symbol_table_test` reproduction
**Touches:** `cc/private/families.bzl`, `examples/conformance`, `docs/features/toolchains.md`
**Status:** Awaiting review
**Decision:** b) drop the flag in the launcher preamble

## Question

Bazel's default `--strip=sometimes` passes `-Wl,-S` (strip debug information only) to the link in
fastbuild. zig's `cc` driver maps every strip-flavoured linker flag — `-Wl,-S` and
`-Wl,--strip-debug` alike — to lld's strip-all `-s`, so a zig-built fastbuild binary loses its whole
`.symtab` along with the debug sections (clang and gcc strip only the debug sections). How should
the zig family handle the strip-debug flag?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) | translate `-Wl,-S` into a spelling that reaches zig's `ld.lld` as strip-debug | no such spelling exists: every driver-level spelling collapses to lld's `-s`, and `zig objcopy --strip-debug` is unimplemented for ELF |
| b) **(recommended)** | drop the strip-debug flag in the zig family's `cxx` launcher preamble (the same normalization the family already does for `-pie`) | the fastbuild binary keeps `.symtab` **and** its debug sections, where clang/gcc strip the debug sections; a size cost in fastbuild |
| c) | leave the flag through | the defect stays: fastbuild zig binaries have no symbol table at all |

**Asker's pick:** b) — the acceptance contract (symbol table kept in fastbuild) is met; the size
cost of unstripped debug info in fastbuild is the accepted deviation, documented in the preamble
comment in `cc/private/families.bzl`. zig's own `ld.lld` subcommand handles `-S` correctly but is
unreachable without bypassing the driver, which owns the crt/libc wiring.

## What was built on it

- `cc/private/families.bzl` — the `cxx` preamble of `FAMILIES["zig"]` drops `-Wl,-S` and
  `-Wl,--strip-debug` beside `-pie`/`-Wl,-pie` (commit `2a1fd37`).
- `examples/conformance//:keeps_symbol_table_test` pins the behaviour: a zig fastbuild binary keeps
  `main` in `.symtab` (`tests/elf_symbols.sh`), in all three compilation modes.
- `docs/features/toolchains.md` documents the zig fastbuild behaviour at wrap.

## To override

- **a)** needs zig to grow a driver-level strip-debug path (none exists in 0.17.1); if upstream adds
  one, the drop becomes a translation — one `case` arm in the `cxx` preamble changes from dropping
  to rewriting the flag, and the preamble comment and feature doc change with it.
- **c)** reverts to the defect: `//:keeps_symbol_table_test` fails again in fastbuild; the fix arm
  in the preamble is deleted and the feature doc's zig paragraph reverts to the stripped behaviour.
