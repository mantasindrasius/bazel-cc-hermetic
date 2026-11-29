# cc.archive loads archives with glob-character file names and gains keep=

**Date:** 2026-11-29
**Type:** Feature
**Files:** `cc/private/archive_repo.bzl`, `cc/extensions.bzl`, `tests/archive_repo_test.sh`, `.github/workflows/ci.yml`

`cc.archive` now loads archives whose file names hold glob characters — a macOS SDK ships
`usr/share/man/man1/[.1`, and the old repository rule turned every unnameable file's name
verbatim into a `glob(…, exclude = …)` pattern, where a `**` inside a name is a loading
error. The repository rule now removes files whose paths hold `"` `:` `\` or the wildcards
`*` `?` from the extracted tree before the generated BUILD file is written; no exclude
pattern ever carries such a name. Bazel 9.3.3 globs have no escape syntax, so removal
replaces the escaping the issue asked for; `[` and `]` are matched literally by globs and
their names stay. The removed files are man pages, systemd units and the like, nothing
compilation reads.

`cc.archive` also gains `keep = [...]`: archive-relative path prefixes (after
`strip_prefix`) to keep; everything else is pruned from the extracted tree before the BUILD
file is generated, so a multi-GB sysroot shrinks to the subtrees a target needs. Empty
keeps the whole archive. Empty directories inside the kept subtrees are still kept alive
with a placeholder file; directories of pruned subtrees do not come back.

Verified by the new end-to-end `tests/archive_repo_test.sh` (a generated tarball carrying
`man/[.1`, `man/w**:v` and `man/s*:t`, plus a `keep` case), run by CI's `extension errors`
job; `bazel test //...` in the root and the `wasi` and `clang` examples stay green.

**Deferred answers** — none; no `#yolo` question was deferred by this change.
