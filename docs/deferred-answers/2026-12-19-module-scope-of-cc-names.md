# 2026-12-19 — How far does module scoping of `cc` names reach?

**Kind:** Product
**Source:** `docs/1-WIP/2026-12-19-cc-non-root-module-tags.md` (PR #53, an independent PR — node H1 of the bazel_esp_idf plan)
**Asked by:** `/plan-red #yolo` row 1 (Plan), opus
**Touches:** `cc/extensions.bzl`, `examples/library_module/`, `tests/fixtures/reserved_name_separator/`, `docs/features/toolchains.md`, `README.md`
**Status:** Awaiting review
**Decision:** a) archives, compilers and targets are all scoped `<module>__<name>`; references resolve inside the declaring module; `__` is reserved in every name of every module

## Question

The developer decided that a non-root module's target is named `<module_name>__<target>` in the
hub and a root target keeps its bare name. Three details were left open:

1. Are archive and compiler names scoped too? (Archive repositories are `cc_archive_<archive>…`,
   so two modules that both declare an archive `zig` collide unless they are.)
2. May a module's tag reference another module's archive or compiler (the root declares a target
   on the library's esp gcc compiler, say)?
3. What stops the root from declaring `lib__x` while module `lib` declares `x`?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | Scope all three kinds of name the same way; a reference names the declaring module's own archive/compiler by its unscoped name; reject `__` in every declared name | No collision is possible by construction; the scoping is one function at collection time, so the hub, the archive rule and `defs.bzl` are unchanged. A root cannot build its own target on a library's compiler (it declares the archive again — downloads are shared by the repository cache through the `sha256`). A name with `__` that worked before now fails |
| b) | Scope all three; allow a qualified cross-module reference (`compiler = "lib__gcc"`) | More reuse, but a library's internal names become part of its public API and a library rename breaks consumers; more validation |
| c) | Scope only target names; detect an archive/compiler clash and fail | Two libraries that both use zig (the common case) cannot be used together |

**Asker's pick:** a) — the narrowest contract that never collides; b) can be added later without
breaking a), and is recorded as a future enhancement (`docs/todo/2026-12-19-cross-module-cc-references.md`).

## What was built on it

- `examples/library_module/modules/toolchains_{a,b,excluded}/MODULE.bazel` — each declares an
  archive `zig`, a compiler `zig` and a target `linux_aarch64`, like the root.
- `examples/library_module/BUILD.bazel` — `cc_target_binary(target = "toolchains_a__linux_aarch64")`
  and `targets.expected`.
- `tests/fixtures/reserved_name_separator/` — the `__` failure.
- `cc/extensions.bzl` at `/green`.

## To override

- b): the collectors accept a qualified reference across modules; a new example case; medium.
- c): only `_collect_targets` qualifies; the example's library modules must use distinct archive
  and compiler names; `reserved_name_separator` may go; small.
