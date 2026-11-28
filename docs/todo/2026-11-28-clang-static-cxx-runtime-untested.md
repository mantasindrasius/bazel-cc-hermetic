# 2026-11-28 — The clang family's `static_cxx_runtime = True` rendering is untested

**Category:** Deferred scope
**Source:** `docs/1-WIP/2026-11-28-bzlmod-n3-clang-sysroot-wasm32.md` (PR #5, stack `#bzlmod` node 3/7)
**Touches:** `cc/private/hub_repo.bzl` (static-C++-runtime args rendering), `cc/private/families.bzl` (clang `static_cxx_flags`), `examples/clang/MODULE.bazel`
**Consent:** recorded deferred answer `docs/deferred-answers/2026-11-28-static-cxx-runtime-attribute.md` — decision a) adds `static_cxx_runtime` to `cc.target` and n3 sets `False` for the Debian sysroot ("no static-runtime test in this example"); decided under `#yolo`, awaiting review
**Status:** Open

## What is left

A test that proves the clang family renders its static C++ runtime at link:
a target with `static_cxx_runtime = True` over the clang family links
`-static-libstdc++` (the family's `static_cxx_flags`) and produces a binary
whose dynamic section names no `libstdc++.so`. The zig family's rendering is
covered by `examples/zig`'s `static_cxx_runtime_test`; the clang family's is
not covered anywhere.

## Why it could not be done now

The only pinned sysroot for the example, Chromium's Debian bullseye amd64
sysroot, ships `libstdc++.so` but **no `libstdc++.a`**, so a
`static_cxx_runtime = True` target cannot link against it. The routes around
this:

- pick a sysroot that has `libstdc++.a` (e.g. a crosstool-NG gcc sysroot) —
  rejected as deferred-answer option b): it needs `--gcc-toolchain` support,
  which is more API than the one-boolean attribute the answer decided on;
- build `libstdc++.a` from source — a new build of a whole toolchain
  component, far outside an example's scope;
- add another archive (a sysroot with `libstdc++.a`) to the example — a new
  external dependency, which needs the developer's explicit consent
  (`AGENTS.md` § Judgment Boundaries).

## What was done instead

`examples/clang` sets `static_cxx_runtime = False` on every target (the
attribute's rendering is dead code for this example), and the family keeps
its `static_cxx_flags = ["-static-libstdc++"]` rendering untested. Noted in
the green stage and in the changeset history entry as a known gap.

## When it becomes possible

When an archive with a static C++ runtime library becomes the example's
sysroot — e.g. a consumer-provided sysroot with `libstdc++.a`, or a later
stack node (n5 wasi-sdk ships static libc++ for wasm, but not a
`libstdc++.a` for linux x86_64 hosts) — the test lands with it.
