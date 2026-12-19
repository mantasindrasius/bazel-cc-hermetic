# cc tags from non-root modules, scoped per module, with cc.exclude_module

**Date:** 2026-12-19
**Type:** Feature
**Files:** `cc/extensions.bzl`, `cc/defs.bzl`, `cc/private/hub_repo.bzl`, `examples/library_module/`, `tests/fixtures/exclude_module_non_root/`, `tests/fixtures/exclude_module_unknown/`, `tests/fixtures/reserved_name_separator/`, `tests/fixtures/non_root_module/` (removed), `README.md`, `docs/architecture.md`, `docs/features/toolchains.md`

The `cc` module extension accepts `cc.archive`, `cc.compiler` and
`cc.target` from every module. The non-root guard is gone; the three
collectors key a non-root module's names as `<module>__<name>` (the root's
stay bare) and resolve `compiler.archive`, `target.compiler` and
`target.sysroot` inside the declaring module, so every generated repository
and hub name is unique by construction and the hub and archive rules need
no knowledge of modules. A name containing `__` fails at module resolution
(the separator is reserved for the scoping), and every `fail()` message
names the module of a non-root tag.

The new root-only tag class `cc.exclude_module(name)` drops the named
module's tags before validation, as if it declared none; from a non-root
module it fails, and a name that is not a non-root module declaring `cc`
tags fails with the sorted list of the modules that do. A library may
`use_repo(cc, "cc_toolchains")` and
`register_toolchains("@cc_toolchains//:all")` itself.

`tests/fixtures/non_root_module` — which pinned the removed root-only
guard — was replaced by `tests/fixtures/exclude_module_non_root` (the one
thing a non-root module still may not do), joined by
`exclude_module_unknown` and `reserved_name_separator`. The new example
workspace `examples/library_module` (root + three local library modules,
one excluded, zig only) proves coexistence, per-module ownership,
exclusion and library-side registration; `tests/run_examples.sh
multi_toolchain` stays green, showing root-only names unchanged.

**Decisions & Trade-offs:**

- The seam is the extension, not the hub: qualifying the keys at collection
  time keeps `cc/private/hub_repo.bzl`, the archive rule and `defs.bzl`
  free of module knowledge (docstrings only there).
- Cross-module references (a target on another module's compiler) are out
  of scope, recorded as `docs/todo/2026-12-19-cross-module-cc-references.md`.
- Constraint labels of a scoped target resolve in the hub's repository
  mapping (bazel_cc_hermetic's dependencies), so a library names
  `@platforms//…` constraints, not labels of its own repository — a
  pre-existing limit, now documented.
