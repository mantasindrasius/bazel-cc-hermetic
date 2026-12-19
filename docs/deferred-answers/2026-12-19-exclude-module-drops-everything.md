# 2026-12-19 — What does `cc.exclude_module` drop, and which modules may it name?

**Kind:** Product
**Source:** `docs/1-WIP/2026-12-19-cc-non-root-module-tags.md` (PR #53, an independent PR — node H1 of the bazel_esp_idf plan)
**Asked by:** `/plan-red #yolo` row 1 (Plan), opus
**Touches:** `cc/extensions.bzl`, `examples/library_module/`, `tests/fixtures/exclude_module_unknown/`, `docs/features/toolchains.md`, `README.md`
**Status:** Awaiting review
**Decision:** a) the excluded module's `cc` tags are ignored as if it declared none; only a non-root module that declares `cc` tags may be named

## Question

The developer decided that the root can drop a library module's toolchains with
`cc.exclude_module(name = "<module>")`, "from registration". Two details were left open:

1. Does exclusion remove only the `toolchain()` registrations, or everything the module's tags
   generate (archive repositories, the platform `@cc_toolchains//:<module>__<target>`, the
   `TARGETS` entry)?
2. Which names may `exclude_module` take, so that "unknown module" can fail with a list?

## Options as asked

| | Option | Consequence |
|---|---|---|
| a) **(recommended)** | Ignore the module's tags entirely, before validation. Known names = the non-root modules that declare at least one `cc.archive`/`cc.compiler`/`cc.target` | One rule, nothing half-generated: no archive repo is even declared, `TARGETS` and the platforms show only what is registered. A label into the excluded module's hub targets (`@cc_toolchains//:lib__x`) fails with "no such target" — the library's own BUILD files must not name its hub platform if it wants to be excludable (bazel_esp_idf uses its own `//esp_idf/platforms:<chip>`). A stale exclusion (the library stopped declaring tags) fails loudly |
| b) | Keep everything but the `toolchain()` declarations | Labels into the excluded module's hub targets stay valid, but `TARGETS` lists targets that have no toolchain, so `cc_target_binary` accepts a name and then fails in toolchain resolution. Its tags are still validated, so a broken library breaks the consumer that tried to switch it off |
| c) | Like a), but any module in the dependency graph may be named (also one that only calls `use_repo`) | A no-op exclusion is silently accepted; the error list would hold modules that have nothing to exclude |

**Asker's pick:** a) — exclusion is the root's escape hatch from a library's toolchains (a consumer
that brings its own host toolchain, say). The escape hatch must also work when the library's tags
do not validate or its archives are unreachable, and the consumer's view (`TARGETS`, platforms)
must match what is registered.

## What was built on it

- `examples/library_module/MODULE.bazel` (`cc.exclude_module(name = "toolchains_excluded")`) and
  `examples/library_module/targets.expected` (no `toolchains_excluded__…` entry) — the red commit
  of this PR.
- `tests/fixtures/exclude_module_unknown/expected_error.txt` — the message
  `modules that declare cc tags: fixture_lib`.
- `cc/extensions.bzl` at `/green`.

## To override

- b): `_cc_impl` filters the excluded module's targets only out of the `toolchain()` rendering;
  `targets.expected` gains `toolchains_excluded__linux_aarch64`; small.
- c): the known-module list is taken from every `module_ctx.modules` entry but the root; the
  fixture's expected list changes; small.
