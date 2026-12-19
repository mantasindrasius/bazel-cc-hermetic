# 2026-12-19 — A `cc` tag that names another module's archive or compiler

**Category:** Future enhancement
**Source:** `docs/1-WIP/2026-12-19-cc-non-root-module-tags.md` (the PR that lets non-root modules declare `cc` tags)
**Touches:** `cc/extensions.bzl` (`_collect_compilers`, `_collect_targets`)
**Status:** Open

## What

A root (or library) module declares a `cc.target` on a compiler, or a `sysroot` archive, that
another module declared — for example a consumer adds an `esp32s3` target on `bazel_esp_idf`'s
xtensa gcc compiler without declaring the six gcc archives again.

## Why it was not done

It was never in scope. The change that lets non-root modules declare `cc` tags resolves every
reference inside the declaring module (deferred answer
`docs/deferred-answers/2026-12-19-module-scope-of-cc-names.md`), so a library's internal archive
and compiler names do not become part of its public API. Today a module that wants another
module's compiler declares the same archive again; the repository cache shares the download
through the `sha256`.

## What would close it

A qualified reference (`compiler = "<module>__<compiler>"`) resolved across modules, a decision on
whether the library's internal names are public API, a fixture for an unknown qualified reference,
and an example case.
