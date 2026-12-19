# cc tags from non-root modules, scoped per module, with cc.exclude_module - PRD

**Date**: 2026-12-19
**PRD Type**: Enhancement

## Affected Features

- **Primary Feature**: [Toolchains](../features/toolchains.md) — the `cc` module extension accepts
  `cc.archive`, `cc.compiler` and `cc.target` from every module, scopes a non-root module's names,
  and gains the root-only tag `cc.exclude_module`.

## Summary

A library module can declare and register its own hermetic C/C++ toolchains. Its names are scoped
to the module, so two modules never collide. The root module stays in control: it can drop every
toolchain of a library module with `cc.exclude_module(name = "<module>")`.

## Background

Today only the root module may use `cc` tags; a non-root module that does fails at module
resolution. A library such as `bazel_esp_idf` (the ESP-IDF rules moving out of this repository)
must then ask every consumer to copy its compiler archives, compilers and targets into the
consumer's own `MODULE.bazel`. For ESP-IDF that is 6 gcc archives, 2 compilers, 4 chip targets and
3 zig host targets — and every consumer must keep them in step with the library's version. The
library knows which compiler it needs; it should declare it.

## Proposed Changes

### What's Changing

- **Any module may declare `cc.archive`, `cc.compiler` and `cc.target`.** The old error
  `only the root module may declare toolchains with cc tags` is removed.
- **A non-root module's names are scoped.** Its archive, compiler and target `foo` become
  `<module_name>__foo` in everything the extension generates: the archive repository
  (`cc_archive_<module_name>__foo…`), the hub's toolchains, the platform
  `@cc_toolchains//:<module_name>__foo`, the constraint value
  `@cc_toolchains//:target_<module_name>__foo`, the `@bazel_cc_hermetic//cc:toolchain` flag value,
  the `cc_target_binary`/`cc_target_test` `target` value and the `objcopy_<…>` alias.
  The root module's names stay bare.
- **References stay inside the module.** A non-root module's `cc.compiler(archive = …)`,
  `cc.target(compiler = …)` and `cc.target(sysroot = …)` name that module's own archives and
  compilers, by their unscoped names.
- **`__` is reserved.** No archive, compiler or target name of any module may contain `__`; this
  keeps a root name from ever equal to a scoped name.
- **`@cc_toolchains//:targets.bzl`** lists every target of every module that is not excluded:
  `TARGETS` (a list) holds the bare root names and the scoped names, and `TARGET_FAMILIES` is keyed
  the same way.
- **New root-only tag `cc.exclude_module(name = "<module>")`.** The named module's `cc` tags are
  ignored as if it declared none: no archive repository, no toolchain, no platform, no `TARGETS`
  entry. A non-root module that uses the tag fails; a name that is not a non-root module declaring
  `cc` tags fails with the list of modules that do.
- **Registration.** `@cc_toolchains//:all` holds the toolchains of the root and of every
  non-excluded module. A library module may `register_toolchains("@cc_toolchains//:all")` itself,
  so its consumer needs no `cc` tag and no `register_toolchains` of its own.

### What's Staying the Same

- A root-only workspace generates exactly the same repositories and hub as before (no name
  changes, the same `TARGETS`).
- Every tag attribute, the families, hosts, the per-target selection machinery and the
  `cc_target_binary`/`cc_target_test`/`platform_binary` rules.
- Every downloaded archive is pinned by `sha256`; no host compiler fallback.

## Impact Analysis

### Technical Impact

- `cc/extensions.bzl` — the guard goes; the collectors qualify non-root names and references; the
  new tag class `exclude_module`.
- `cc/private/hub_repo.bzl`, `cc/defs.bzl` — docstrings only (they already work on whatever names
  the extension passes).
- No new `bazel_dep`, no new compiler archive (the new example reuses zig 0.17.1, already pinned in
  `examples/zig`).

### User Impact

- **Non-breaking for root-only workspaces.**
- **Breaking only for a name with `__`** in it (none in this repository's examples).
- A library module that declares toolchains: its consumer can name its targets as
  `<module_name>__<target>` and can drop them with `cc.exclude_module`.

## Implementation Plan

1. `cc/extensions.bzl`: remove the guard; qualify the names; resolve references in the declaring
   module; reject `__`; add `exclude_module` with its two failures.
2. Tests: `examples/library_module/` (three library modules and a root) and three fixtures under
   `tests/fixtures/`.
3. Docs at wrap: `README.md`, `docs/features/toolchains.md`, `docs/architecture.md`.

## Acceptance Criteria

- [ ] A non-root module's `cc.archive`/`cc.compiler`/`cc.target` make toolchains; a binary built
      for `<module>__<target>` is an ELF for that target, built by that module's toolchain
      (`tests/run_examples.sh library_module`) ([Toolchains](../features/toolchains.md))
- [ ] Two library modules and the root each declare an archive `zig`, a compiler `zig` and a target
      `linux_aarch64`; all three coexist, and `TARGETS` lists `linux_aarch64`,
      `toolchains_a__linux_aarch64`, `toolchains_b__linux_aarch64`
- [ ] A consumer that calls no `register_toolchains` gets a library module's toolchains through
      the library's own registration
- [ ] `cc.exclude_module(name = "toolchains_excluded")` in the root drops that module's targets
      from `TARGETS` and from registration
- [ ] `cc.exclude_module` in a non-root module fails: `only the root module may use cc.exclude_module`
- [ ] `cc.exclude_module` naming an unknown module fails and lists the modules that declare `cc` tags
- [ ] A name with `__` fails: `has '__' in its name, which is reserved for module-scoped names`
- [ ] Existing behaviour holds: `bazel test //cc/...`, `tests/extension_errors_test.sh`,
      `tests/run_examples.sh multi_toolchain`

## References

### Affected Features (Complete List)

- [Toolchains](../features/toolchains.md) — Core capabilities (non-root use), a new section on
  toolchains from library modules, the acceptance criteria (the `non_root_module` fixture is
  replaced)

### Related Documentation

- The consumer of this interface: `bazel_esp_idf` (github.com/mantasindrasius/bazel-esp-idf), plan
  nodes H1 (this PR) and E2.
- `README.md` § *The `cc` module extension*; `docs/architecture.md` § *The `cc` module extension*.
